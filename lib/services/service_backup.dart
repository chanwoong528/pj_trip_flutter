import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/services/photo_backup.dart';
import 'package:pj_trip/utils/date_key.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 미리보기 시점에는 파일을 추가하거나 DB를 변경하지 않는다.
typedef PickedBackup = ({
  BackupPreview preview,
  Future<int> Function() restore,
});

class ServiceBackup {
  ServiceBackup(this._repository);

  final TravelRepository _repository;

  /// 일정과 개인 기록은 JSON, 사용자가 사진까지 선택한 경우에만 ZIP을 만든다.
  Future<void> exportAndShare({
    Rect? sharePositionOrigin,
    bool includePhotos = false,
  }) async {
    final directory = await (await getTemporaryDirectory()).createTemp(
      'trip_export_',
    );
    try {
      final ext = includePhotos ? 'zip' : 'json';
      final fileName = 'trip_backup_${toDateKey(DateTime.now())}.$ext';
      final file = File(join(directory.path, fileName));
      if (includePhotos) {
        await PhotoBackup(_repository).write(file);
      } else {
        final backup = await _repository.exportBackup();
        await file.writeAsString(jsonEncode(backup));
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: includePhotos ? 'application/zip' : 'application/json',
            ),
          ],
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } finally {
      // 앱이 이번 내보내기만을 위해 만든 임시 사본이다.
      try {
        await directory.delete(recursive: true);
      } on FileSystemException catch (error) {
        logErrorSafely('Could not clear backup cache', error);
      }
    }
  }

  Future<File?> pickFile() async {
    final pickedFiles = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json', 'zip'],
    );
    final path = pickedFiles.firstOrNull?.path;
    return path == null ? null : File(path);
  }

  Future<PickedBackup> readBackup(File file) async {
    if (extension(file.path).toLowerCase() == '.zip') {
      final archive = PhotoBackup(_repository);
      final info = await file.stat();
      final preview = await archive.preview(file);
      return (
        preview: preview,
        restore: () async {
          final latest = await file.stat();
          if (info.size != latest.size || info.modified != latest.modified) {
            throw const FormatException('Backup changed after preview.');
          }
          return archive.restore(file);
        },
      );
    }
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Not a trip backup file.');
    }
    return (
      preview: _repository.previewBackup(decoded),
      restore: () => _repository.importBackup(decoded),
    );
  }
}
