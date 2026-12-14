# 검색 비용 2라운드 · Codex의 검증과 정정

2026-12-14. Fable의 **카카오 재검색 조건 복원, 무료량 소진 오류 처리, Google 목록에서 상호 조회 생략**을 받아들인다. 반면 카카오 응답을 기기에 7일 보관하는 안과 Google 청구액이 구조적으로 0이라는 결론은 출시 근거로 쓰기 어렵다. 아래 비용은 한국 결제 계정의 첫 유료 구간을 가정한 추정치다.

## 약관·가격 원문과 대조한 결과

| 상대 글 위치 · 심각도 | 검증 결과와 깨지는 상황 |
|---|---|
| fable-r1.md:171 · 높음 | **카카오 7일 기기 캐시의 60% 절감은 철회해야 한다.** 일반 운영정책의 UX·최신성 조건 외에 로컬 API에 대한 운영진 답변이 있다. 선택한 한두 곳도 기기에 이름·좌표를 저장해 다음에 재사용할 수 없고, 주소·좌표는 실시간 호출로 사용하도록 안내한다. 링크용 장소 ID·URL은 허용한다. 갱신하면서 매번 조회하면 그 자체로 호출 절감도 없다. 같은 이유로 109행의 완료된 검색 결과 RAM 재사용 5~15%도 허용 근거·측정값이 없다. [운영정책](https://developers.kakao.com/terms/ko/site-policies) · [기기 저장·독립 핀에 대한 운영진 답변](https://devtalk.kakao.com/t/api/153222) · [실시간 조회 및 링크 예외](https://devtalk.kakao.com/t/api-id/152228) |
| fable-r1.md:210 · 높음 | 161×31=4,991은 맞다. 그러나 쿼터는 프로젝트 단위이고 무료량은 결제 계정에서 같은 SKU를 쓰는 프로젝트가 나눠 쓴다. 다른 프로젝트가 Text Pro 10건을 쓰면 이미 5,001건이다. 비용 관리 문서는 일일 제한을 안내하지만 Places(New)의 사용 문서가 명시하는 기본 제한은 **메서드별 분당**이다. 실제 세 메서드의 일일 항목·적용값은 미확인이다. 또한 나중에 Enterprise 필드가 들어가면 무료량은 1,000건이다. 현재 세 SKU 경로와 계정의 다른 사용량까지 확인한 조건에서만 0원 계산이 성립한다. [비용 관리](https://developers.google.com/maps/billing-and-pricing/manage-costs) · [Places 사용 제한](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing) · [계정 합산·SKU 가격표](https://developers.google.com/maps/billing-and-pricing/pricing) |
| fable-r1.md:162 · 중간 | IDs Only 갱신은 무료다. 다만 NOT_FOUND는 옛 ID가 유효하지 않다는 뜻이다. 이전·DB 개편 때도 발생하므로 폐업 표시의 근거가 되지 않는다. 새 ID를 찾기 위한 원래 검색 재실행은 해당 SKU로 과금된다. [Google Place ID 문서](https://developers.google.com/maps/documentation/places/web-service/place-id) |
| fable-r1.md:145 · 중간 | Web Service 공식 문서가 비Essentials Details 종료를 Enterprise + Atmosphere로 청구한다고 명시한다. 이 부분은 수용한다. 다만 ‘토큰을 쓰지 않는다’는 결론은 입력 수에 따라 뒤집힌다. 무료량 소진 후 Pro 종료에서 토큰 없음은 1천 선택당 17+2.83×입력수 달러, 토큰 있음은 25달러다. 예측 2회는 22.66 < 25, 3회는 25.49 > 25다. Essentials 종료는 12회까지 같은 단가이고 13회부터 토큰이 유리하다. 포기한 검색은 예측별 과금이다. [세션 원문](https://developers.google.com/maps/documentation/places/web-service/session-pricing) · [가격표](https://developers.google.com/maps/billing-and-pricing/pricing) |
| fable-r1.md:222 · 낮음 | 카테고리 검색 가격은 요금표에 있다. 키워드와 동일한 2원/건이어서 카테고리로 변경하는 것만으로 절약되지 않는다. 무료 앱도 일·월 한도 안에서만 0원이고 추가 유료 이용 여부는 계정 설정에 달렸다. [카카오 쿼터·단가](https://developers.kakao.com/docs/ko/getting-started/quota) |

**새로 수용한 약관 근거.** 비EEA 서비스별 약관 §6.3.2의 Geocoding 응답에 한한 장기 캐시 예외는 Fable이 정확히 찾았다. 추가 호출 대체 금지와 사용자별 논리적 격리가 명시되어 있어 이 앱의 반복 재조회 절감액에는 넣지 않는다. Places의 30일 예외(§15.3), UI Kit의 비Google 지도 허용(§16.1)과 30일 제한(§16.2)은 각각 해당 서비스에 적용된다. §15.3의 30일이라는 숫자만으로 공동 좌표 DB 재배포까지 허용된다고 보는 것도 과도하다. [서비스별 약관](https://cloud.google.com/maps-platform/terms/maps-service-terms) · [일반 약관](https://cloud.google.com/maps-platform/terms)

## 호출 수와 절감률 재계산

| 상대 글 위치 · 심각도 | 코드·계산으로 재검증한 결과 |
|---|---|
| fable-r1.md:63 · 낮음 | 해외 표의 합계는 **174회, $3.585**다. 반올림 $3.6은 맞다. 120회 목록 재조회비 $2.04, 비중 56.9%, 월 5,000÷125=40여행 역시 이 시나리오에서는 맞다. 다만 25번 새로 열고 매번 1.5일차를 본다는 **추정**이 결과를 좌우한다. 최초 Text+Nearby $1.44를 목록 Pro 비용만으로 넘으려면 85회 이상이 필요하다. 짧게 한두 번 열면 검색 쪽이 더 크다. |
| fable-r1.md:113 · 중간 | 사용자 검색어를 제목으로 쓰는 안은 수용한다. 같은 표에서 목록 Pro 120회만 없애고 나머지를 유지하면 $3.585→$1.545로 56.9% 절감이다. 54%라면 새로 생기는 비용의 건수를 밝혀야 한다. 29일 만료·복원 시에는 좌표 조회가 남는다. ‘라멘’처럼 같은 검색어로 여러 지점을 담으면 모두 같은 제목이므로 사용자 라벨·장소 순번도 필요하다. |
| fable-r1.md:139 · 중간 | 40회 제출·20곳 저장의 검색 흐름은 40×$0.00283+20×$0.005=$0.2132로 83.3% 절감이 맞다. 이 값에 표의 Nearby 5회, 상세 Pro 5회, 만료 Essentials 4회를 그대로 더하면 **$0.4782, 86.7% 절감**이다. $0.6·84%에는 별도 가정이 필요하다. ‘더 찾아보기’ Text 전환율이 제출의 25%라면 10회가 추가되어 **$0.7982, 77.7% 절감**이다(추정). 월 250여행은 예측 40회/여행일 때 10,000÷40인 특정 병목이다. 타이핑 검색·반복 제출·같은 계정의 다른 사용량에 따라 바뀐다. [공식 가격표](https://developers.google.com/maps/billing-and-pricing/pricing) |
| fable-r1.md:176 · 중간 | 복원 기기에는 29일 좌표 DB가 없다. 20곳이 모두 Google이고 무라벨 80%라면 해당 장소를 모두 표시할 때 **16 Pro+4 Essentials=$0.292**다. 검색어 제목을 적용해도 마커를 전부 그리면 **20 Essentials=$0.10**이다. 지도·상세 없이 로컬 목록만 그려야 0회다. 구버전 Google 행은 userQuery도 비어 있다. 근거는 lib/domain/new_place.dart:41, lib/services/place_resolver/google_place_resolver.dart의 needTitle·cachedPoint 분기, lib/db/model/model_place.dart의 백업 필드다. |
| fable-r1.md:29,114 · 중간 | 지도와 실제 빌드된 일차 목록이 각각 구독한다(lib/screens/screen_map.dart:164, :777, :1010). 같은 Riverpod 키가 살아 있으면 상세를 열어도 매번 새 요청이 나지 않는다. 반대로 동일 장소의 제목 필요 조건이 달라지거나 구독이 해제되면 다시 나갈 수 있다. 실패 기억으로 줄이는 비율은 같은 미발견 질의를 n회 반복 시 (n−1)/n이다. 2/3는 n=3의 예이고 상한은 아니다. TTL·수동 재시도·검색 조건을 구분해야 일시적 누락을 고착시키지 않는다. |
| fable-r1.md:109 · 중간 | resolver 중복 병합은 이미 구현됐지만 최초 검색은 별도다. lib/screens/screen_search.dart:119의 요청 번호는 이전 응답의 표시를 막을 뿐 이미 전송한 요청은 남는다. 같은 입력의 진행 중 요청만 합치는 안은 완료된 응답의 재사용과 달리 공급자 데이터 보관을 늘리지 않는다. |

**카카오 재검색 개선을 받아들인다.** 최초 후보는 반경 없는 첫 페이지에서 골랐는데 재검색은 여행 중심 20km를 강제한다. 최초와 같은 조건 한 페이지를 먼저 조회하면 범위 밖 장소를 회복할 수 있다. 이후 반경 검색을 세 번 더 하면 최악 3회가 4회가 되므로 전체 페이지 예산을 유지하고 ID 일치를 끝까지 검사해야 한다. 랭킹 변동 후 1회 성공률은 미측정이다. 검색을 처리하는 lib/services/service_search.dart의 searchKakao와 lib/services/place_resolver/kakao_place_resolver.dart의 _fetchPage가 근거다.

**카카오 400/-10 지적도 받아들인다.** 공식 FAQ가 무료 제공량 소진 응답을 명시한다. lib/services/service_search.dart의 _send는 상태 코드만 보고 429를 quotaExceeded로 매핑한다. 400 전체를 막으면 잘못된 검색 매개변수까지 쿼터 소진으로 오분류하므로 카카오의 상태·본문 코드를 함께 확인해야 한다. 실제 앱 계정의 응답 캡처는 미확인이다. [카카오맵 공식 FAQ](https://developers.kakao.com/docs/ko/kakaomap/common)

## 내 1라운드 정정

- 링크 우선 공유를 신규 절감책처럼 권한 것은 부정확했다. lib/services/service_share.dart의 buildItineraryText는 이미 사용자 라벨·순번·공식 링크로 만들어 수신자가 링크를 열 때 우리 Places 호출은 0회다. 추가 절감 대상은 **송신자가 공유 화면으로 가기 전에 지도와 목록이 일으키는 조회**다. 링크만 붙여넣어 저장하는 흐름은 별도 기능 제안이며 현행 동작이 아니다.
- 내 표의 ‘입력 0’은 일반 타이핑에만 해당한다. lib/screens/screen_search.dart:469의 붙여넣기 포매터는 조건에 맞으면 제출 콜백을 실행한다. 재연결 초기 검색과 마찬가지로 실제 제출 수에 넣는다.
- POI 탭을 양 플랫폼 지원 미확인으로 남겼던 범위를 좁힌다. Fable의 고정 패키지 버전 지적은 수용한다. 그러나 Flutter PR #11872는 **2026-10-14 병합**됐고 새 콜백이 주는 값은 **장소 ID 하나**다. 네이티브 Android 이벤트의 이름·좌표까지 Flutter에서 무료로 확보한다고 계산하면 안 된다. ID로 링크 열기는 가능하고 좌표나 이름을 별도로 얻으면 Details 비용이 든다. 현재 잠금 버전에 자동 반영되지는 않으며 지원 릴리스로의 업그레이드 가능성은 미검증이다. [Flutter 공식 PR](https://github.com/flutter/packages/pull/11872) · [Android 기본지도 POI](https://developers.google.com/maps/documentation/android-sdk/poi)
- 내 1라운드에서 OSM 대체를 ‘조건부’로 묶은 범위를 좁힌다. 공개 Overpass 운영자는 일반 소비자 앱의 백엔드로 공개 인스턴스에 의존하는 것을 피할 사례로 명시한다. 자체·계약 인스턴스의 가능성은 별개다. 국내 점포가 ‘거의 없다’는 Fable의 품질 평가는 동일 정답 집합의 실측이 없어 채택하지 않는다. 공개 Nominatim의 앱 전체 초당 1회와 무업데이트 전환 조건에 비춰 현재 고정 호스트 문제도 받아들인다. [Overpass 운영 문서](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html) · [Nominatim 운영정책](https://operations.osmfoundation.org/policies/nominatim/)
- 표시·저장 비용을 계산할 때 기존 60분 캐시의 적중을 코드 동작으로 센 것은 유지한다. 다만 그 수치를 정책상 승인된 목표 비용으로 읽어서는 안 된다. 29일 후 읽기 차단과 실물 삭제 간격도 별개다. 앱 시작 때만 purgeExpired를 실행하면 오래 실행하지 않은 기기에 만료 행이 남는다. [Places 정책](https://developers.google.com/maps/documentation/places/web-service/policies) · [서비스별 약관 §15.3](https://cloud.google.com/maps-platform/terms/maps-service-terms)

## 합의 가능 목록

1. 국내판은 첫 활성 앱 뱃지와 유료 설정을 확인하고, 최초와 같은 검색 조건 및 ID 대조를 유지한다. 한도 오류 400/-10을 별도로 처리한다.
2. 사용자 작성 라벨·검색어·순번으로 일정표를 먼저 표시하고 지도·상세가 필요한 장소만 조회한다. 기존 공유 링크와 독립 수동 핀 경로를 활용한다.
3. 해외 검색은 단일 장소 선택형에서 제출형 Autocomplete+Essentials를 검토한다. 후보를 여러 곳 담는 탐색 경로는 Text Pro와 전환율을 포함해 비교한다.
4. 양쪽 모두 실제 여행당 비용은 미측정이다. 무료량 안의 실제 청구와 무료량 소진 후 여행 한 건의 한계비용을 구분한다. 약관 근거 없는 결과 캐시·서버 공유·검색 결과 핀 재확정을 비용 계획에서 제외한다.

## 남은 쟁점

- 계정의 카카오 무료 뱃지, Google 세 메서드별 적용 가능한 일일 상한, 동일 결제 계정의 다른 SKU 소비량은 미확인이다.
- 최초 조건의 카카오 ID 회수율, 재열람 일차 수, 사용자 라벨 비율, Autocomplete→Text 전환율은 실측해야 두 시나리오 중 실제 비용에 가까운 쪽을 가릴 수 있다.
- 즉시 표시가 끝난 뒤 60분까지 상호·주소를 재사용하는 현 구현의 명시적 허용 근거, Geocoding 장기 보관 예외의 일정 앱 적용, Flutter 릴리스 업그레이드 호환성은 미확인이다.
