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

  /// 사용자가 고른 백업 파일을 가져온다. 가져온 여행 수를 반환하고,
  /// 선택을 취소하면 null을 반환한다. 형식이 잘못되면 [FormatException].
  Future<int?> pickAndImport() async {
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
    return _repository.importBackup(decoded);
  }
}
