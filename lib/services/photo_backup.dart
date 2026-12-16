import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/utils/safe_log.dart';

const _maxPhotos = 5000;
const _maxZipSize = 1024 * 1024 * 1024;
const _maxEntrySize = 8 * 1024 * 1024;
const _version = 1;
const _manifest = 'backup.json';
final _photoPath = RegExp(r'^photos/[A-Za-z0-9_-]+\.jpg$');
final _random = Random.secure();

/// 이름은 여행·일차·사진 표시 순서에 따른 일련번호다. 원래 ID나 경로를 쓰지 않는다.
String _name(int index) =>
    index == 0 ? _manifest : 'photos/${index.toString().padLeft(5, '0')}.jpg';

void _require(bool valid) {
  if (!valid) throw const FormatException('Invalid trip photo backup.');
}

/// 화면에서만 문제 사진을 안내한다. 예외 메시지에는 이름과 파일 경로를 넣지 않는다.
class UnreadableBackupPhoto extends FormatException {
  const UnreadableBackupPhoto(
    this.travelName,
    this.tripId,
    this.day,
    this.number,
  ) : super('Unreadable backup photo.');
  final String travelName;
  final int tripId;
  final int day;
  final int number;
}

typedef _Attachment = ({
  (int, int) day,
  int number,
  String createdAt,
  bool cover,
  int? placeIndex,
});
typedef _Contents = ({
  Map<String, dynamic> backup,
  BackupPreview preview,
  Map<(int, int), List<RestoredPhoto>> restored,
});

/// 개인용 ZIP. 기존 v2 JSON의 일차에 확정 사진 목록과 표지 선택만 더한다.
/// 모든 파일은 STORE로 기록한다. 미리보기와 복원 모두 한 장씩 같은 검사를 거친다.
class PhotoBackup {
  const PhotoBackup(this._repository);
  final TravelRepository _repository;

  /// [output]은 새 파일이어야 한다. 도중에 실패하면 이 작업의 미완성 ZIP만 치운다.
  Future<void> write(File output) async {
    final snapshot = await _repository.exportWithPhotos();
    _require(snapshot.files.length <= _maxPhotos);
    snapshot.backup['photoBackupVersion'] = _version;
    final manifest = utf8.encode(jsonEncode(snapshot.backup));
    _require(manifest.length <= _maxEntrySize);
    // 복원할 수 없는 본문이라면 대용량 사진 파일을 쓰기 전에 실패를 알린다.
    _repository.previewBackup(snapshot.backup);
    final pictures = _attachments(snapshot.backup, snapshot.files.length);

    await output.create(exclusive: true);
    try {
      final sink = OutputFileStream(output.path);
      try {
        final encoder = ZipEncoder()..startEncode(sink);
        void add(int index, Uint8List data) {
          _require(sink.length + data.length <= _maxZipSize);
          encoder.add(
            ArchiveFile.bytes(_name(index), data)
              ..compression = CompressionType.none,
          );
        }

        add(0, manifest);
        for (final (index, photo) in snapshot.files.indexed) {
          late final Uint8List data;
          try {
            data = await _readPhoto(photo.filePath);
          } catch (error) {
            if (error is! FormatException && error is! FileSystemException) {
              rethrow;
            }
            final picture = pictures[index];
            final (travel, day) = picture.day;
            throw UnreadableBackupPhoto(
              snapshot.backup['travels'][travel]['travelName'] as String,
              photo.tripId,
              day + 1,
              picture.number,
            );
          }
          add(index + 1, data);
        }
        encoder.endEncode();
        _require(sink.length <= _maxZipSize);
      } finally {
        await sink.close();
      }
    } catch (_) {
      try {
        await output.delete();
      } on FileSystemException catch (error) {
        logErrorSafely('Incomplete photo backup cleanup failed', error);
      }
      rethrow;
    }
  }

  Future<Uint8List> _readPhoto(String path) async {
    _require(_photoPath.hasMatch(path));
    final file = await _repository.photos.file(path);
    _require(
      await FileSystemEntity.type(file.path, followLinks: false) ==
          FileSystemEntityType.file,
    );
    final source = await file.open();
    try {
      final length = await source.length();
      _require(length > 0 && length <= _maxEntrySize);
      final data = await source.read(length);
      _require(data.length == length);
      await _validateJpeg(data);
      return data;
    } finally {
      await source.close();
    }
  }

  Future<BackupPreview> preview(File input) async =>
      (await _read(input)).preview;

  Future<int> restore(File input) async {
    final created = <String>[];
    try {
      // 다시 열어 검사하므로 미리보기 이후 파일이 바뀌어도 검사하지 않은 바이트를 쓰지 않는다.
      final data = await _read(input, created: created);
      return await _repository.importWithPhotos(data.backup, data.restored);
    } catch (_) {
      await _repository.photos.removeFiles(created);
      rethrow;
    }
  }

  Future<_Contents> _read(File input, {List<String>? created}) async {
    final stream = InputFileStream(input.path);
    try {
      final entries = _directory(stream);
      final json = jsonDecode(utf8.decode(_readEntry(stream, entries.first)));
      if (json is! Map<String, dynamic> ||
          json['version'] != 2 ||
          json['photoBackupVersion'] is! int ||
          json['photoBackupVersion'] != _version) {
        throw const FormatException('Unsupported trip photo backup.');
      }
      final summary = _repository.previewBackup(json);
      final pictures = _attachments(json, entries.length - 1);
      final restored = <(int, int), List<RestoredPhoto>>{};
      for (final (index, picture) in pictures.indexed) {
        final bytes = _readEntry(stream, entries[index + 1]);
        await _validateJpeg(bytes);
        if (created == null) continue;
        final id = List.generate(
          16,
          (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
        final path = 'photos/$id.jpg';
        final file = await _repository.photos.file(path);
        await file.create(recursive: true, exclusive: true);
        created.add(path);
        await file.writeAsBytes(bytes, flush: true);
        (restored[picture.day] ??= []).add((
          id: id,
          createdAt: picture.createdAt,
          cover: picture.cover,
          placeIndex: picture.placeIndex,
        ));
      }
      return (
        backup: json,
        restored: restored,
        preview: BackupPreview(
          travelCount: summary.travelCount,
          legacyPlaceCount: summary.legacyPlaceCount,
          photoCount: pictures.length,
        ),
      );
    } on ArchiveException {
      throw const FormatException('Invalid backup ZIP.');
    } on RangeError {
      throw const FormatException('Invalid backup length.');
    } on TypeError {
      throw const FormatException('Invalid backup metadata.');
    } finally {
      await stream.close();
    }
  }
}

List<_Attachment> _attachments(Map<String, dynamic> backup, int count) {
  final pictures = <_Attachment>[];
  final travels = (backup['travels'] as List).cast<Map<String, dynamic>>();
  for (final (i, travel) in travels.indexed) {
    final days = (travel['trips'] as List).cast<Map<String, dynamic>>();
    for (final (j, day) in days.indexed) {
      final photos = (day['photos'] as List).cast<Map<String, dynamic>>();
      _require(pictures.length + photos.length <= count);
      final labels = <int, int>{};
      if (day.containsKey('photoPlaces')) {
        final entries = day['photoPlaces'] as List;
        _require(entries.length <= photos.length);
        final placeCount = (day['places'] as List).length;
        for (final entry in entries.cast<Map<String, dynamic>>()) {
          final p = entry['photo'] as int;
          final k = entry['place'] as int;
          _require(
            entry.length == 2 &&
                p >= 0 &&
                p < photos.length &&
                k >= 0 &&
                k < placeCount &&
                !labels.containsKey(p),
          );
          labels[p] = k;
        }
      }
      var hasCover = false;
      for (final (position, photo) in photos.indexed) {
        _require(
          photo.keys.every((key) => key == 'createdAt' || key == 'cover'),
        );
        final time = photo['createdAt'] as String;
        _require(
          time.length <= 40 &&
              (time.isEmpty || DateTime.tryParse(time) != null),
        );
        final cover = photo['cover'] as bool? ?? false;
        _require(!cover || !hasCover);
        if (cover) hasCover = true;
        pictures.add((
          day: (i, j),
          number: position + 1,
          createdAt: time,
          cover: cover,
          placeIndex: labels[position],
        ));
      }
    }
  }
  _require(pictures.length == count);
  return pictures;
}

/// 일반 ZIP 압축 해제기를 호출하지 않는다. 중앙 목록을 한정된 크기로 읽고,
/// 중복이나 경로 조작, 파일 중첩, 압축, 암호화, 링크 등 앱이 쓰지 않는 형식을 거절한다.
List<ZipFileHeader> _directory(InputFileStream stream) {
  final length = stream.length;
  _require(length >= ZipDirectory.eocdSize && length <= _maxZipSize);
  final end = length - ZipDirectory.eocdSize;
  stream.setPosition(end);
  _require(
    stream.readUint32() == ZipDirectory.eocdSignature &&
        stream.readUint32() == 0,
  );
  final count = stream.readUint16();
  _require(
    count > 0 && count <= _maxPhotos + 1 && stream.readUint16() == count,
  );
  final size = stream.readUint32();
  final start = stream.readUint32();
  _require(
    size <= count * 128 && start + size == end && stream.readUint16() == 0,
  );
  stream.setPosition(start);
  final directory = InputMemoryStream(stream.readBytes(size).toUint8List());
  final entries = <ZipFileHeader>[];
  var offset = 0;
  for (var index = 0; index < count; index++) {
    _require(
      directory.length >= 46 &&
          directory.readUint32() == ZipFileHeader.signature,
    );
    final header = ZipFileHeader()..read(directory, verify: true);
    final extra = header.extraField;
    final flags = header.generalPurposeBitFlag;
    final mode = (header.externalFileAttributes >> 16) & 0xf000;
    _require(
      header.filename == _name(index) &&
          header.localHeaderOffset == offset &&
          header.diskNumberStart == 0 &&
          header.fileComment.isEmpty &&
          (flags == 0 || flags == 0x800) &&
          (mode == 0 || mode == 0x8000) &&
          header.externalFileAttributes & 0x10 == 0 &&
          header.compressionMethod == ZipFile.zipCompressionStore &&
          header.compressedSize == header.uncompressedSize &&
          header.uncompressedSize > 0 &&
          header.uncompressedSize <= _maxEntrySize &&
          // archive 패키지가 넣는 수정 시각(UT) 외의 확장 필드는 허용하지 않는다.
          (extra == null ||
              (extra.length == 9 &&
                  extra[0] == 0x55 &&
                  extra[1] == 0x54 &&
                  extra[2] == 5 &&
                  extra[3] == 0 &&
                  extra[4] == 1)),
    );
    offset += 30 + header.filename.length + header.uncompressedSize;
    _require(offset <= start);
    entries.add(header);
  }
  _require(directory.isEOS && offset == start);
  return entries;
}

/// 로컬 헤더와 중앙 목록의 이름, 방식, 크기, CRC가 모두 일치해야 한다.
Uint8List _readEntry(InputFileStream input, ZipFileHeader header) {
  input.setPosition(header.localHeaderOffset);
  _require(input.readUint32() == ZipFile.zipSignature);
  input.skip(2);
  _require(
    input.readUint16() == header.generalPurposeBitFlag &&
        input.readUint16() == ZipFile.zipCompressionStore,
  );
  input.skip(4);
  _require(
    input.readUint32() == header.crc32 &&
        input.readUint32() == header.compressedSize &&
        input.readUint32() == header.uncompressedSize &&
        input.readUint16() == header.filename.length &&
        input.readUint16() == 0 &&
        input.readString(size: header.filename.length, utf8: false) ==
            header.filename,
  );
  final bytes = input.readBytes(header.uncompressedSize).toUint8List();
  _require(
    bytes.length == header.uncompressedSize && getCrc32(bytes) == header.crc32,
  );
  return bytes;
}

/// JPEG 표식뿐 아니라 전체 크기와 실제 디코딩도 확인한다. 축소 디코딩으로 메모리를 제한한다.
Future<void> _validateJpeg(Uint8List bytes) async {
  _require(
    bytes.length >= 4 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[bytes.length - 2] == 0xff &&
        bytes.last == 0xd9,
  );
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final image = await ui.ImageDescriptor.encoded(buffer);
      try {
        _require(
          image.width > 0 &&
              image.height > 0 &&
              image.width <= 4096 &&
              image.height <= 4096 &&
              image.width * image.height <= 8000000,
        );
        final codec = await image.instantiateCodec(
          targetWidth: 64,
          targetHeight: 64,
        );
        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      } finally {
        image.dispose();
      }
    } finally {
      buffer.dispose();
    }
  } catch (_) {
    throw const FormatException('Invalid photo in trip backup.');
  }
}
