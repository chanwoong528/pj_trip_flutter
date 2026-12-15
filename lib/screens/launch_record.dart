import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

/// 앱을 설치한 뒤 한 번이라도 제대로 시작했는지 기억한다.
/// 스플래시는 첫 실행에만 전체 애니메이션을 보여 주는 데 쓴다.
abstract interface class LaunchRecord {
  /// 아직 한 번도 시작을 마친 적이 없으면 true.
  Future<bool> isFirstLaunch();

  /// 시작을 마쳤다고 기록한다. 이미 기록돼 있으면 아무것도 하지 않는다.
  Future<void> markLaunched();
}

/// 앱 지원 폴더의 빈 표시 파일로 첫 실행 여부를 기록한다(새 패키지 없이).
/// 앱을 지우면 폴더도 지워지므로 다시 설치하면 다시 첫 실행이 된다.
class FileLaunchRecord implements LaunchRecord {
  const FileLaunchRecord();

  static const String _markerFileName = 'first_launch_done';

  Future<File> _markerFile() async {
    final directory = await getApplicationSupportDirectory();
    return File(join(directory.path, _markerFileName));
  }

  @override
  Future<bool> isFirstLaunch() async {
    final marker = await _markerFile();
    return !await marker.exists();
  }

  @override
  Future<void> markLaunched() async {
    final marker = await _markerFile();
    if (await marker.exists()) return;
    await marker.create(recursive: true);
  }
}
