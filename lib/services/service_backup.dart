import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/utils/date_key.dart';

const String _backupFileExtension = 'json';

/// 여행 데이터를 JSON 파일로 내보내고(공유 시트) 다시 가져온다.
/// 서버가 없으므로 기기 변경·재설치 시 데이터를 옮기는 유일한 수단이다.
class ServiceBackup {
  ServiceBackup(this._repository);

  final TravelRepository _repository;

  /// 백업 파일을 만들어 공유 시트로 넘긴다(파일 앱 저장, 메일, 메신저 등).
  Future<void> exportAndShare({Rect? sharePositionOrigin}) async {
    final backup = await _repository.exportBackup();
    final directory = await getTemporaryDirectory();
    final fileName =
        'trip_backup_${toDateKey(DateTime.now())}.$_backupFileExtension';
    final file = File(join(directory.path, fileName));
    await file.writeAsString(jsonEncode(backup));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// 사용자가 백업 파일을 고르게 하고 그 내용을 읽는다. 아직 DB에는 쓰지 않는다.
  /// 선택을 취소하면 null. JSON이 아니거나 형식이 다르면 [FormatException].
  Future<Map<String, dynamic>?> pickBackup() async {
    final pickedFiles = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [_backupFileExtension],
    );
    final path = pickedFiles.firstOrNull?.path;
    if (path == null) return null;

    final decoded = jsonDecode(await File(path).readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Not a trip backup file.');
    }
    return decoded;
  }

  /// 가져오기 확인에 보여줄 요약(추가될 여행 수, 재연결이 필요한 구버전 장소 수).
  BackupPreview preview(Map<String, dynamic> backup) {
    return _repository.previewBackup(backup);
  }

  /// 읽어 둔 백업을 기존 여행에 추가한다. 가져온 여행 수를 반환.
  Future<int> importBackup(Map<String, dynamic> backup) {
    return _repository.importBackup(backup);
  }
}
