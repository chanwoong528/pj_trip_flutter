import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_search.dart';

/// 검색 실패를 사용자에게 보여 줄 문구로 바꾼다.
///
/// 한도 초과는 다시 시도해도 소용없으므로 네트워크 오류 문구와 구분한다.
String searchErrorMessage(AppLocalizations l10n, SearchException error) {
  if (error.failure == SearchFailure.quotaExceeded) {
    return l10n.searchQuotaExceeded;
  }
  return l10n.searchFailed;
}
