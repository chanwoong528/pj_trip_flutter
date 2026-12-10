/// 저장을 기다린 뒤 결과에 따라 이어지는 동작을 고른다.
///
/// - 저장이 실패하면 [onFailed]만 부르고 [onSaved]는 부르지 않는다.
/// - 기다리는 동안 화면이 닫혔으면([isActive]가 false) 아무것도 부르지 않는다.
///   닫힌 화면의 상태(훅)를 건드리지 않기 위해서다.
Future<void> saveThen({
  required Future<void> Function() save,
  required bool Function() isActive,
  required void Function() onSaved,
  required void Function(Object error) onFailed,
}) async {
  try {
    await save();
  } catch (error) {
    if (isActive()) onFailed(error);
    return;
  }
  if (!isActive()) return;
  onSaved();
}
