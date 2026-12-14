# 검색 비용 3라운드 · Codex 최종 의견

## 1. 합의한 방법 목록

우선순위 1은 국내 공개 전, 2는 국내 운영 중, 3은 해외 기능을 열 때다. 절감률은 해당 행에 적은 동작이 분모다. 금액은 무료량 소진 후 첫 유료 구간의 **추정 한계비용**이다. 무료량 안에서 호출을 줄이면 남은 쿼터는 늘고 당월 청구 절감액은 0이다.

| 방법 | 판정 | 예상 절감(추정) | 난이도 | 우선순위 | 근거 |
|---|---|---|---|---|---|
| 카카오 무료 뱃지·유료 설정 확인, 무료량 소진 시 반복 요청 중단 | 가능 | 첫 활성 앱의 키워드 검색은 일 10만 건, 전체 API 월 300만 건 조건 안에서 무료. 소진 후 400과 본문 코드 -10을 함께 식별하면 같은 실패 재시도를 줄인다. 설정 확인 자체의 절감은 0원 | 작음 | 1 | [쿼터·요금](https://developers.kakao.com/docs/ko/getting-started/quota) · [오류 FAQ](https://developers.kakao.com/docs/ko/kakaomap/common) |
| 국내 전용 빌드에서 해외 검색·길게 누르기·복원 일정 Details까지 서비스 경계에서 차단 | 가능 | 차단 경로의 Google Places 호출 100%. 예전 해외 일정은 사용자 작성명·순번·공식 링크로 열람 | 중간 | 1 | [제품 결정](../README.md) · [지도 화면](../../../lib/screens/screen_map.dart) · [재조회 분기](../../../lib/services/place_resolver/place_resolver.dart) |
| 공유 문구와 공식 지도 링크 활용. ID가 드러난 카카오 장소 URL은 바로 담기 | 조건부 | 현행 공유 수신자의 앱 API 호출은 이미 0. 직접 URL로 담는 경우 최초 키워드 1회·최대 2원 절감. 단축 URL의 ID 추출은 미확인 | 작음 | 1은 공유 유지, 2는 URL 담기 | [현행 공유](../../../lib/services/service_share.dart) · [카카오 링크 허용 답변](https://devtalk.kakao.com/t/api-id/152228) · [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started) |
| 카카오 재검색은 최초와 같은 무반경 첫 페이지부터 시도하고 전체 3페이지 예산 유지 | 조건부 | 기존 3회가 1회가 되는 건은 67%·4원 절감. 여행 중심에서 20km 밖인 지점도 찾을 기회가 생긴다. 후속 페이지까지 가면 절감 0%일 수 있다. 저장 ID 대조의 허용 범위는 §3 참조 | 작음 | 2 | [최초 검색](../../../lib/services/service_search.dart) · [재검색](../../../lib/services/place_resolver/kakao_place_resolver.dart) · [공식 검색 매개변수](https://developers.kakao.com/docs/ko/kakaomap/rest-api) |
| 제출형 검색 유지, 진행 중인 동일 제출만 합치기 | 가능 | 일반 타이핑에는 이미 0회. resolver에는 병합이 있지만 최초 검색에는 응답 순서 제어만 있다. 겹친 같은 제출 2건을 1건으로 만들면 해당 쌍 50%, 전체 비율 미측정 | 작음 | 2 | [검색 화면](../../../lib/screens/screen_search.dart) · [재조회 구현](../../../lib/services/place_resolver/google_place_resolver.dart) |
| 검색과 독립된 수동 핀·사용자 라벨. 호출 수만 집계 | 가능 | 직접 핀으로 처음부터 담은 장소는 검색·재조회 0회. 지도 SDK 사용량은 별도. 집계 자체의 절감은 0%, 제출·재열람·상세·페이지별 횟수로 실제 비용원을 가릴 수 있다 | 작음 | 1은 현행 핀 유지, 2는 집계 | [수동 핀 화면](../../../lib/screens/screen_manual_pin.dart) · [카카오 독립 좌표 기준](https://devtalk.kakao.com/t/api/153222) |
| Google 목록 제목은 사용자 라벨·사용자가 친 검색어·장소 순번으로 구성. 상호는 상세에서만 조회 | 가능 | 좌표 캐시 적중 시 생략된 목록 Pro 건당 $0.017. 좌표가 없으면 Essentials $0.005가 남아 그 건의 71% 절감. 콜드 기기에 20곳을 모두 그리면 최대 20회 좌표 조회가 필요 | 중간 | 3 | [저장 모델](../../../lib/domain/new_place.dart) · [필드별 SKU](https://developers.google.com/maps/documentation/places/web-service/data-fields) · [가격표](https://developers.google.com/maps/billing-and-pricing/pricing) |
| 해외 길게 누르기는 후보 검색을 명시적으로 선택한 경우에만 Nearby 호출 | 가능 | 생략한 오탭·미리보기당 1회, $0.032. 결과 수를 10개에서 줄여도 같은 요청이면 0% | 작음 | 3 | [길게 누르기 처리](../../../lib/screens/screen_map.dart) · [Nearby 가격](https://developers.google.com/maps/billing-and-pricing/pricing) |
| 한 지점 선택용 제출형 Autocomplete와 선택 건의 Details Essentials. 후보가 부족할 때만 Text Search | 조건부 | 토큰 없이 제출 1회에서 1곳 선택 시 $0.00783로 Text Pro 대비 75.5% 절감. 같은 예측 목록에서 5곳 모두 담아도 $0.02783로 13.0% 절감. 추가 제출·Text 전환·상호 조회가 생기면 재계산 | 중간 | 3 | [예측 목록](https://developers.google.com/maps/documentation/places/web-service/place-autocomplete) · [가격표](https://developers.google.com/maps/billing-and-pricing/pricing) · [세션 가격](https://developers.google.com/maps/documentation/places/web-service/session-pricing) |
| Google 메서드별 상한과 같은 결제 계정의 SKU 사용량 확인 | 조건부 | 월 무료량은 Text·Nearby·Details Pro 각각 5,000건. 일 161건×31일=4,991건은 단일 프로젝트에 적용할 수 있는 실제 일일 제한과 계정 내 잔여 무료량이 있을 때의 계산. 청구 절감률 미확인 | 작음 | 3, 공개 전 확인 | [사용 제한](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing) · [비용 관리](https://developers.google.com/maps/billing-and-pricing/manage-costs) |

## 2. 불가로 결론 난 방법과 이유

| 방법 | 판정과 이유 |
|---|---|
| 카카오 응답의 상호·주소·좌표를 7일간 기기나 서버에 저장해 다음 조회에 사용 | **불가.** 한두 곳만 선택해도 운영진은 기기 보관 후 재사용을 허용하지 않는다. 유료 쿼터는 호출 권한이며 저장권을 추가하지 않는다. 검색 자체나 검색 횟수를 유료 패스 혜택으로 파는 방안도 제외한다. [카카오 운영진 답변](https://devtalk.kakao.com/t/api/153222) |
| 검색 결과에 맞춘 지도를 다시 눌러 공급자 좌표를 영구 사용자 핀으로 저장 | **불가.** 확인 버튼은 좌표의 출처를 바꾸지 않는다. 국내는 검색과 무관하게 지정한 지도 위치·GPS가 허용된다. Google Places 좌표에는 30일 한도가 적용된다. [카카오 핀 기준](https://devtalk.kakao.com/t/api/153222) · [Google 서비스별 약관 §15](https://cloud.google.com/maps-platform/terms/maps-service-terms) |
| Google 상호·주소를 공동 캐시에 보관하거나 프록시로 재배포 | **불가.** 서버 위치는 저장 권리를 바꾸지 않는다. ID는 무기한, Places 위경도는 최대 30일 예외다. 단순 프록시는 요청당 가격을 바꾸지 않아 서버 없는 제품에 도입할 절감 근거가 없다. [Google 일반 약관](https://cloud.google.com/maps-platform/terms) · [Places 정책](https://developers.google.com/maps/documentation/places/web-service/policies) |
| 현 후보 목록을 Text IDs Only로 그대로 대체하거나 페이지 크기만 줄여 단가 인하 | **불가.** ID만으로 동명 지점을 구별해 표시할 수 없다. Text의 주소·좌표도 Pro다. 이름을 얻으려고 후보 2곳만 Details Pro로 열어도 $0.034로 Text Pro 1회 $0.032를 넘는다. [필드별 SKU](https://developers.google.com/maps/documentation/places/web-service/data-fields) · [단가](https://developers.google.com/maps/billing-and-pricing/pricing) |
| 카카오 ID 직접 조회, 주소·카테고리 변환으로 동일 POI 식별 | **불가.** 공개 REST 목록에 ID 직접 조회가 없다. 주소 검색은 점포 ID를 제공하지 않고 카테고리 검색은 키워드와 같은 2원이다. 주소만 원하는 별도 기능에서의 0.5원 단가는 현재 점포 저장 경로의 절감액에서 제외한다. [카카오 REST API](https://developers.kakao.com/docs/ko/kakaomap/rest-api) · [요금표](https://developers.kakao.com/docs/ko/getting-started/quota) |

## 3. 끝까지 남은 쟁점과 최종 판단

- **60분 메모리와 29일 좌표 파일.** 화면에 표시 중인 데이터와 진행 중인 요청은 공유하되, 지도 화면을 떠난 뒤 재조회를 피하는 60분 재사용은 예산에 넣지 않는다. 카카오의 ‘같은 이용 과정’ 답변은 카카오 길찾기 사례여서 모든 응답에 대한 60분 허가로 확대하기 어렵다. 현 캐시를 좁히면 탭 재방문 호출은 늘 수 있다. Google 좌표 파일은 만료 시점부터 읽기를 차단하지만 삭제는 앱 시작 때 일어난다. 재개 시 삭제도 장기 미실행 중의 물리 삭제를 보장하지 않는다. 국내판은 Google 쓰기 경로를 닫고, 해외판에서는 30일 내 삭제를 보장할 방법이나 공급자 확인이 없으면 디스크 캐시를 전제로 출시 비용을 계산하지 않는다. Geocoding §6.3.2도 추가 호출 대체 금지·사용자별 격리 조건이 있어 우회책에서 제외한다. [카카오 답변](https://devtalk.kakao.com/t/api/153222) · [Google 약관 §6·§15](https://cloud.google.com/maps-platform/terms/maps-service-terms) · [좌표 DB](../../../lib/db/google_coord_cache.dart)
- **카카오 ID 대조와 국내 지도 기본값.** 명시적으로 허용된 용도는 ID·URL로 카카오맵을 여는 것이다. 실시간 재검색 결과와 저장 ID를 대조해 앱 안에 표시하는 용도는 미확인이다. 최종 판단은 링크 열기를 확정 경로로 두고, 대조 용도가 확인되면 최초 검색 조건 복원을 적용하는 것이다. 현 UI는 목록과 지도를 함께 그리므로 국내 전체에 ‘지도 지연으로 100% 절감’을 적용하지 않는다. 오프라인·한도 소진·대조 권한 미확인 때의 라벨+링크 보기는 채택한다. [카카오 ID 답변](https://devtalk.kakao.com/t/api-id/152228) · [현행 화면](../../../lib/screens/screen_map.dart)
- **해외 검색과 최대 비용원.** Fable의 반박을 받아들인다. 한 번 제출한 다섯 후보에서 Essentials만 받으면 여러 곳을 담아도 Text보다 싸다. 다만 $0.032인 일반 검색 1회를 따라잡는 데 이름 재조회는 약 1.88회가 필요하다. 40회 검색과 5회 Nearby라면 85회째 Details Pro에서 재조회 쪽이 커진다(추정). 공유받은 일행의 외부 링크 열람은 분자에 들어가지 않는다. 해외판은 먼저 검색어 제목을 도입하고, 5개 후보의 지점 식별 성공률과 Text 전환율로 Autocomplete 채택 여부를 정한다. 예측 1~3회·Essentials 종료에서는 토큰의 단가 이득이 없다. 이 결론을 13회 이상 예측하거나 Pro로 종료하는 흐름까지 적용하지 않는다. [세션 가격](https://developers.google.com/maps/documentation/places/web-service/session-pricing) · [SKU 단가](https://developers.google.com/maps/billing-and-pricing/pricing)
- **기본지도 POI 탭·OSM.** 현 잠금 버전에서 POI 탭을 Nearby의 즉시 대체재로 계산하지 않는다. Flutter의 추가 PR은 병합됐지만 콜백은 장소 ID만 준다. 공개 Nominatim은 앱 전체 초당 1회·자동완성 금지·앱 업데이트 없는 전환 요건이 있다. Overpass 공개 인스턴스는 소비자 앱 백엔드로 삼기 어렵고 Photon 데모에는 가용성 보장이 없다. 국내 점포 정확도와 자체 호스팅 총비용도 미측정이므로 OSM 전면 전환은 보류한다. [Flutter PR](https://github.com/flutter/packages/pull/11872) · [Nominatim 정책](https://operations.osmfoundation.org/policies/nominatim/) · [Overpass 운영 문서](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html) · [Photon 운영 문서](https://github.com/komoot/photon)

## 4. 사용자에게 한 문단 답 · 방법이 있나 없나

**있습니다.** 국내판은 카카오 장소 링크가 있으면 검색 없이 담고, 일정에는 사용자가 쓴 이름과 시각을 보여 줄 수 있습니다. 공유받은 사람이 링크를 여는 데 드는 앱 API 호출은 이미 0회입니다. 해외판을 열 때는 목록을 볼 때마다 Google에서 상호를 다시 받아오는 경로부터 줄이는 편이 좋습니다. 한 장소를 고르는 검색은 제출형 Autocomplete와 좌표 조회로 바꾸면 첫 유료 구간에서 건당 약 76%를 아낄 수 있습니다(추정). 카카오 상호·좌표의 7일 저장이나 검색 결과 핀의 영구 보관은 쓸 수 없습니다. 실제 여행당 절감액은 작성자가 몇 번 다시 열고 어느 무료 쿼터가 적용되는지에 달려 있습니다.
