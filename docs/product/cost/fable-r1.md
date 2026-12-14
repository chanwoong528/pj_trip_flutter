# 검색 비용 — Fable 1라운드 독립 의견 (2026-12-14)

코드는 `release-prep` 브랜치 작업본을 직접 읽었다. 약관·가격은 2026-12-14에 공식 페이지를 내려받아 원문을 확인했다. codex-*.md는 읽지 않았다.

## 한 줄 답

- **줄일 수 있다.** 다만 "정책이 허용하는 새 캐싱"으로 줄일 여지는 작다. 크게 줄이는 방법은 **재조회가 필요 없게 화면을 바꾸는 것**과 **더 싼 SKU로 바꾸는 것**이다.
- **국내(카카오)는 비용 문제가 사실상 없다.** 이 앱이 개발자 계정에서 카카오맵을 처음 켠 앱이면 키워드 검색이 하루 10만 건 무료다. 아니면 건당 2원이다. 먼저 콘솔에서 [카카오맵 무료 쿼터] 뱃지를 확인해야 한다.
- **해외(구글)의 최대 비용원은 검색이 아니라 재조회다.** 이름을 쓰지 않고 담은 장소는 앱을 켤 때마다 Place Details Pro(1,000건당 $17)를 부른다. 무료 구간도 검색(여행 약 125건/월)보다 재조회(약 40건/월, 추정)가 먼저 바닥난다.
- **안 되는 것:** 구글 상호·주소 저장, 검색 결과 좌표를 "사용자 핀"으로 바꿔 저장하기, 카카오 장소 ID 조회, 서버 공유 캐시로 구글 콘텐츠 재사용.

## 1. 실제 호출 패턴 (코드에서 센 것)

### 1-1. 호출이 나는 곳 전부

| # | 위치 | 언제 | 호출 | 과금 단위 |
|---|---|---|---|---|
| A | `lib/screens/screen_search.dart:128-134` | 검색을 **제출**할 때(엔터, 붙여넣기, 다시 시도, 다시 연결 화면 진입) | 국내: 카카오 키워드 1회(1쪽, 15건) / 해외: 구글 Text Search 1회 | 카카오 키워드 / **Text Search Pro** |
| B | `lib/screens/screen_map.dart:428` | 국내 지도 길게 누르기 | 카카오 좌표→주소 1회 | 좌표→주소 |
| C | `lib/screens/screen_map.dart:438` | 해외 지도 길게 누르기 | 구글 Nearby Search 1회(반경 100m, 10건) | **Nearby Search Pro** |
| D | `lib/screens/screen_map.dart:131`, `:511` → `lib/services/place_resolver/*` | 보고 있는 일차의 장소 표시, 상세 시트 열기 | 아래 1-2 | 카카오 키워드 / Place Details |
| E | `lib/screens/screen_travel.dart:78` | 여행지(도시) 검색 제출 | Nominatim 1회 | 무료 |

타이핑마다 부르는 호출은 없다(`screen_search.dart:494-501`은 `onSubmitted`만 쓴다). 디바운스로 줄일 것이 없다.

### 1-2. 재조회(D)가 실제로 부르는 횟수

- **세션 메모리 캐시:** 60분(`lib/constant/constant.dart:81`). 앱을 끄면 사라진다. 방금 담은 장소는 캐시에 넣으므로 그 세션에는 호출이 없다(`screen_map.dart:256-281`).
- **보이는 일차만** 재조회한다(`screen_map.dart:164`, `:1010`). 다른 일차는 탭을 넘길 때 부른다.
- **구글** (`google_place_resolver.dart:65-98`)
  - 사용자 이름이 **없는** 장소: 목록에 상호가 필요해서 `displayName, formattedAddress, location`을 요청한다 → **Place Details Pro**. 세션마다 장소당 1회.
  - 사용자 이름이 **있는** 장소: 좌표만 필요하다. 29일 좌표 캐시가 있으면 0회, 만료됐으면 `location`만 요청 → Place Details Essentials 1회.
  - 상세 시트는 이름이 있어도 상호를 요청한다(`screen_map.dart:512`) → Pro 1회(세션 캐시에 상호가 없을 때).
- **카카오** (`kakao_place_resolver.dart:44-70`)
  - 장소마다 저장된 검색어로 키워드 검색을 다시 한다. 1쪽에서 ID를 찾으면 1회, 못 찾으면 최대 3회(`constant.dart:87`).
  - 같은 검색어로 담은 장소들은 한 번에 풀린다(`:61`, `:75`).
  - **못 찾은 결과는 캐시하지 않는다.** 일차 탭을 나갔다 오거나 상세를 열 때마다 최대 3회를 다시 부른다.

### 1-3. 여행 1건당 호출 수 (추정)

가정(모두 추정): 국내 2박 3일·15곳·검색 30회·길게 누르기 5회·앱을 새로 켠 세션 16회. 해외 4박 5일·20곳·검색 40회·길게 누르기 5회·새 세션 25회·이름 없이 담은 비율 80%. 세션당 일차 1.5개를 본다.

**국내(카카오)**

| 항목 | 호출 수 | 유료일 때 |
|---|---|---|
| 검색(A) | 30 | 60원 |
| 길게 누르기(B) | 5 | 2.5원 |
| 재조회(D) | 120(모두 1쪽에서 찾음) ~ 360(모두 못 찾음) | 240 ~ 720원 |
| 합계 | **155 ~ 395** | **약 300 ~ 780원** |

재조회가 77~91%다. 무료 쿼터 적용 앱이면 0원이다.

**해외(구글)**

| 항목 | 호출 수 | 단가(1건) | 비용 |
|---|---|---|---|
| Text Search Pro(A) | 40 | $0.032 | $1.28 |
| Nearby Search Pro(C) | 5 | $0.032 | $0.16 |
| Place Details Pro, 목록 재조회(D) | 25 × 1.5 × 4곳 × 0.8 = 120 | $0.017 | $2.04 |
| Place Details Pro, 상세 열기(D) | 5 | $0.017 | $0.09 |
| Place Details Essentials, 좌표 만료 후(D) | 4 | $0.005 | $0.02 |
| 합계 | 174 | | **약 $3.6** |

- **가장 큰 비용원: 이름 없는 장소의 목록 재조회(약 57%).** 그다음이 검색(36%)이다.
- 무료 구간(SKU마다 따로 계산)으로 보면 Text Search Pro는 여행 125건/월, Place Details Pro는 **약 40건/월**이다. FACTS.md의 "여행 약 125건/월"은 재조회를 빼고 계산한 값이다.

## 2. 가격·한도 확인 결과 (공식 문서)

**구글** — [가격표](https://developers.google.com/maps/billing-and-pricing/pricing), [필드별 SKU](https://developers.google.com/maps/documentation/places/web-service/data-fields), [과금 안내](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing)

| SKU | 무료/월 | 1,000건당(첫 구간) | 우리 코드 |
|---|---|---|---|
| Text Search Pro | 5,000 | $32.00 | 검색 |
| Nearby Search Pro | 5,000 | $32.00 | 길게 누르기 |
| Place Details Pro | 5,000 | $17.00 | `displayName` 포함 재조회 |
| Place Details Essentials | 10,000 | $5.00 | `location`·`formattedAddress`만 |
| Place Details Essentials (IDs Only) | 무제한 | 무료 | 안 씀 |
| Text Search Essentials (IDs Only) | 무제한 | 무료 | 안 씀 |
| Autocomplete Requests | 10,000 | $2.83 | 안 씀 |
| Autocomplete Session Usage | 무제한 | 무료 | 안 씀 |
| Maps SDK(Android/iOS 지도 표시) | 무제한 | 무료 | 지도 |

- FACTS.md의 "$32, 월 5,000건"은 **맞다**. 독일어 페이지의 $25는 미확인이다(둘째 구간 $25.60일 수 있음, 추정).
- 필드 마스크에 Pro 필드가 하나라도 있으면 Pro로 과금된다. `displayName`은 Pro다. `formattedAddress`·`location`은 Place Details에서는 Essentials지만 **Text Search·Nearby Search에서는 Pro**다.

**카카오** — [쿼터](https://developers.kakao.com/docs/latest/ko/getting-started/quota), [카카오맵 이해하기](https://developers.kakao.com/docs/latest/ko/kakaomap/common), [변경 공지](https://devtalk.kakao.com/t/api/150222)

| API | 무료(일) | 초과 요금 |
|---|---|---|
| 키워드로 장소 검색 | 100,000건 | 2원/건 |
| 좌표로 주소 변환 | 100,000건 | 0.5원/건 |
| 지도 Android/iOS SDK | 300,000건 | 0.1원/건 |
| 전체 API 합계(월) | 3,000,000건 | |

- 무료 쿼터는 개발자 계정에서 **카카오맵 API를 처음 활성화한 앱에만** 준다(2026-07-21부터). 그 앱에는 앱 정보에 [카카오맵 무료 쿼터] 뱃지가 붙는다.
- **FACTS.md와 다른 점:** 카카오맵 문서는 무료 제공량을 다 쓰면 **HTTP 400과 에러 코드 `-10`**을 돌려준다고 쓴다. 429가 아니다. 우리 코드는 429만 한도 초과로 본다(`service_search.dart:312-316`). 카카오 한도 초과는 "그 밖의 실패"로 처리되어 10분 차단도, 안내 문구도 작동하지 않을 수 있다. 실제 응답은 미확인이다.

## 3. 항목별 판정

절감률은 위 1-3의 여행 1건 모델 기준 추정이다. 구현 비용은 S(반나절), M(1~2일), L(그 이상)이다.

### 3-1. 호출 수 줄이기

| 방법 | 판정 | 근거 | 절감(추정) | 비용 |
|---|---|---|---|---|
| 디바운스·제출 시에만 검색 | 이미 됨 | 1-1 | 0 | — |
| 중복 요청 합치기 | 이미 됨 | `google_place_resolver.dart:51`, `kakao_place_resolver.dart:75` | 0 | — |
| 같은 검색어 재제출을 세션 메모리에서 답하기 | 가능 | 디스크에 쓰지 않는다 | 검색의 5~15% | S |
| 페이지 크기 조정 | 효과 없음 | 두 공급자 모두 요청 단위 과금이다 | 0 | — |
| 필드 마스크 축소(검색) | **불가** | Text Search는 이름·주소·좌표가 모두 Pro다. 무료인 IDs Only는 ID만 준다 | — | — |
| 세션 토큰 | 효과 없음 | 아래 3-2 | 0 | — |
| **구글: 목록 제목에 상호 대신 사용자 검색어 쓰기** | **가능** | 아래 ① | 해외 여행비의 약 54% | S |
| **카카오: 못 찾은 결과를 세션에 기억** | 가능 | 디스크에 쓰지 않는다 | 최악의 경우 재조회의 최대 2/3 | S |
| **카카오: 처음 검색과 같은 조건으로 1쪽부터 재검색** | 가능 | 아래 ② | 재조회 호출을 장소당 1회에 가깝게 | S |
| 상세 시트에서 이름 있는 장소는 주소·좌표만 요청 | 가능 | `formattedAddress`·`location`은 Essentials | 해당 호출의 71% (절대액은 작음) | S |
| 세션 캐시 60분을 더 길게 | 조건부 | 메모리 보관 기간을 정한 조항은 못 찾았다(미확인). 회색 지대다 | 재조회의 10~30% | S |

**① 구글 재조회를 없애는 가장 싼 방법.** 지금은 구글 장소를 담을 때 검색어를 버린다(`lib/domain/new_place.dart:41-44`). 검색어는 사용자 입력이므로 저장할 수 있다(카카오는 이미 저장한다). 목록 제목을 "사용자 이름 → 사용자 검색어 → 장소 N" 순서로 바꾸면 목록·지도는 좌표만 필요해진다. 좌표는 29일 캐시에 있으므로 호출이 0이 된다. 상호는 상세 시트를 열 때만 조회한다. 단점은 검색어가 "라멘"처럼 뭉뚱그려진 경우 제목도 그렇게 보인다는 것이다.

**② 카카오 재조회 조건이 처음 검색과 다르다.** 검색 화면은 중심·반경 없이 1쪽만 보여 준다(`service_search.dart:113-116`). 사용자가 고른 장소는 그 1쪽 안에 있었다. 재조회는 여행지 중심에서 반경 20km로 제한한다(`kakao_place_resolver.dart:77-85`, `constant.dart:89`). 그래서
- 여행지 중심에서 20km 넘게 떨어진 장소(제주시 중심 기준 서귀포·성산 등)는 **영영 못 찾는다.** 볼 때마다 최대 3회를 쓰고 "다시 연결"로 표시된다.
- 순위가 달라져 2~3쪽까지 가는 경우가 생긴다.

처음 검색과 같은 조건(중심·반경 없음)으로 먼저 부르면 1회로 끝날 가능성이 가장 높다. 이것은 비용보다 정확도 문제에 가깝다. 실제 재현은 하지 않았다(코드에서 읽은 위험).

### 3-2. 더 싼 SKU·API

| 방법 | 판정 | 근거 | 절감(추정) | 비용 |
|---|---|---|---|---|
| **구글: Text Search → Autocomplete(제출형) + 담을 때 Place Details Essentials(`location`)** | **조건부** | 아래 ③ | 검색비 $1.28 → 약 $0.21 (−83%) | M |
| 구글: Text Search Essentials(IDs Only) | **불가** | ID만 온다. 이름을 보이려면 결과마다 Place Details Pro가 필요해 더 비싸다 | — | — |
| 구글: Autocomplete 세션 가격 | 효과 없음 | 아래 ④ | 0 | — |
| 구글: Nearby Search 대체 | 조건부 | 길게 누르기를 "직접 핀"으로 보내면 0원. 기능이 줄어든다 | $0.16/여행 | S |
| 구글: Places UI Kit | 미확인 | 비구글 지도와 함께 써도 된다([서비스별 약관 16.1](https://cloud.google.com/maps-platform/terms/maps-service-terms)). Flutter 지원과 SKU 대응은 확인 못 했다 | — | L |
| 카카오: 키워드 검색 대신 다른 엔드포인트 | **불가** | 주소 검색(0.5원)은 상호를 못 찾는다. 카테고리 검색은 질의어를 받지 않는다 | — | — |
| 카카오: 장소 ID로 조회 | **불가** | 공식 REST API 목록에 없다([REST API](https://developers.kakao.com/docs/latest/ko/kakaomap/rest-api)). `place.map.kakao.com` 페이지를 긁는 것은 약관 위반이다 | — | — |

**③ Autocomplete 전환.** Autocomplete (New)는 요청당 $0.00283이고 무료가 월 10,000건이다. 응답에 장소 이름·보조 주소·place ID가 온다. 좌표는 없으므로 담을 때 Place Details를 `location`만으로 한 번 부른다($0.005, 무료 월 10,000건). ①과 함께 쓰면 여행 1건이 약 $3.6 → **약 $0.6**(−84%)이 되고, 무료 구간은 여행 약 40건 → **약 250건/월**로 늘어난다(추정).
- 잃는 것: 결과가 최대 5개다. "시부야 라멘 맛집" 같은 탐색형 검색에 약하다([Autocomplete 문서](https://developers.google.com/maps/documentation/places/web-service/place-autocomplete)). 그래서 "조건부"다. 결과가 마음에 안 들 때만 "더 찾아보기"로 Text Search를 부르는 2단 구조가 필요하다.
- Nominatim과 달리 구글 Autocomplete는 타이핑마다 불러도 되지만, 그러면 호출 수가 늘어난다. 제출형을 유지한다.

**④ 세션 토큰이 도움이 안 되는 이유.** [세션 가격 문서](https://developers.google.com/maps/documentation/places/web-service/session-pricing) 기준:
- Essentials 필드로 끝나는 세션은 **처음 12회까지 Autocomplete 요청을 그대로 과금**한다. 13회째부터만 무료다. 제출형은 세션당 1~3회라서 이득이 없다.
- Pro 이상 필드(`displayName` 등)로 끝나는 세션은 Autocomplete는 무료지만, 종료 요청이 **필드와 무관하게 Place Details Enterprise + Atmosphere**($25/1,000건, 무료 월 1,000건)로 과금된다고 적혀 있다. 세션 토큰을 붙인 채 `displayName`을 요청하면 오히려 비싸진다. **세션 토큰은 쓰지 않는 쪽이 안전하다.**

### 3-3. 정책이 허용하는 캐싱

**구글 (원문 확인)**

| 대상 | 판정 | 원문 |
|---|---|---|
| place ID | 무기한 저장 가능 | "Customer may cache … place_id from Places API" — [서비스별 약관 A.3](https://cloud.google.com/maps-platform/terms/maps-service-terms). "You can therefore store place ID values indefinitely." — [Places 정책](https://developers.google.com/maps/documentation/places/web-service/policies) |
| 좌표 | 30일까지 | "Customer may temporarily cache latitude and longitude values from the Places API for up to 30 consecutive calendar days, after which Customer must delete" — 서비스별 약관 15.3 |
| 상호·주소 | **불가** | "copy and save business names, addresses, or user reviews" 금지 — [본 약관 3.2.3(a)(iii)](https://cloud.google.com/maps-platform/terms). 캐시는 서비스별 약관이 명시한 것만 — 3.2.3(b) |
| 구글 좌표를 카카오 지도에 표시 | **불가** | "must not use Google Maps Content from the Places API in conjunction with a non-Google map" — 15.2. 현재 코드가 이미 지킨다(`lib/domain/map_pin.dart:9-16`) |

- 현재 구현(ID 무기한, 좌표 29일, 나머지 메모리)이 허용 범위를 거의 다 쓰고 있다. **Places API 안에서 더 캐시할 수 있는 것은 없다.**
- **새로 찾은 조항 — Geocoding API 6.3.2:** 좌표·`formatted_address`·구조화 주소를 "indefinitely cache" 할 수 있다. 조건은 ⓐ 요청한 앱의 최종 사용자 기능에만 쓰고 ⓑ "only where the cache is not used as a replacement for making an additional call to the Services" ⓒ 사용자별로 분리하는 것이다. Geocoding API는 place ID로도 조회된다($5/1,000건, 무료 월 10,000건).
  - 판정: **조건부, 해석 위험.** ⓑ가 "호출을 아끼려는 캐시"를 막는 문장으로 읽힐 수 있다. 예시(사진에 위치 붙이기)는 사용자 기록 저장에 가깝다. 상호는 여기에도 없다.
  - 절감은 작다. 좌표 재조회는 이미 29일에 1회($0.005)다. 얻는 것은 오프라인에서도 핀이 남는다는 점이다. 쓰려면 구글 영업·법무 확인이 필요하다.
- **place ID 갱신은 무료다.** 12개월 넘은 ID는 Place Details(IDs Only)로 무료 갱신할 수 있다([Place ID 문서](https://developers.google.com/maps/documentation/places/web-service/place-id)). 폐업 여부(`NOT_FOUND`)도 이 무료 호출로 알 수 있다.

**카카오 (원문 확인)**

- [운영정책 제5조(금지된 행동)](https://developers.kakao.com/terms/latest/ko/site-policies), 2026-04-20 시행: "앱에서 **사용자 환경을 개선하기 위한 목적 외** 다른 목적으로 카카오에서 받은 데이터를 캐시하거나 **캐시 후 최신 데이터로 유지하지 않는 행위**"를 금지한다.
- [서비스 약관 제11조 ③](https://developers.kakao.com/terms/latest/ko/site-terms), 2026-02-06 시행: 서비스로 얻은 정보를 "카카오의 사전 승낙 없이, 복사, 복제, 변경 … 기타의 방법으로 사용하거나 이를 타인에게 제공할 수 없습니다."
- 카카오맵 문서([이해하기](https://developers.kakao.com/docs/latest/ko/kakaomap/common), [REST API](https://developers.kakao.com/docs/latest/ko/kakaomap/rest-api))에서 로컬 API 결과 저장을 따로 제한하는 조항은 **찾지 못했다(미확인).**

판정: **조건부.** 운영정책 문언만 보면 "사용자 경험 개선 목적 + 최신 유지"인 캐시는 금지 대상이 아니다. 현재 구현(아무것도 저장 안 함)은 필요한 것보다 엄격하다. 다만 제11조 ③의 "복사·복제 금지"와 긴장이 있다. 내 해석은 다음과 같다.
- 기기 캐시 폴더에 상호·주소·좌표를 짧은 기한(예: 7일)으로 두고 볼 때 갱신하는 것: 문언상 가능해 보인다. 재조회 약 60% 감소(추정), 비용 M.
- 백업 JSON·공유 문구·서버에 넣는 것: "복제", "타인에게 제공"에 걸린다. **불가.**
- 무료 쿼터 앱이라면 비용 이득은 0이다. 얻는 것은 속도와 오프라인 표시다. 하려면 [데브톡](https://devtalk.kakao.com/c/map-api/101)에 서면으로 물은 뒤에 한다.

**세션 메모리 캐시와 기기 간 공유**
- 세션 캐시는 그 기기, 그 실행에만 있다. 백업에는 ID·검색어·사용자 입력만 들어가므로 복원한 기기는 전부 다시 조회한다(해외 20곳이면 Place Details Pro 20회, ①을 하면 0회).
- 일행은 공유 문구와 공식 링크만 받는다(`lib/services/service_share.dart`). **받는 사람 쪽 API 호출은 0이다.** 공유가 늘어도 비용은 총무 수에만 비례한다.
- 기기 간에 공급자 데이터를 나르는 방법은 두 공급자 모두 약관상 없다.

### 3-4. 구조를 바꾸는 방법

| 방법 | 판정 | 근거 | 절감(추정) | 비용 |
|---|---|---|---|---|
| 검색과 분리된 "직접 핀"(현행) | 가능 | 좌표가 API 응답이 아니라 사용자 탭에서 나온다. 무기한 저장, 호출 0 | 그 장소의 재조회 100% | 이미 됨 |
| **검색 결과 위치에 핀을 놓고 사용자가 "확정"** | **불가** | 그 좌표는 공급자 응답이다. 버튼을 누른다고 사용자 입력이 되지 않는다. 구글은 30일 넘는 좌표 저장이 된다(15.3 위반) | — | — |
| 검색 결과 마커 없이, 사용자가 기본 지도를 보고 직접 탭해 위치 고정(선택 기능) | 조건부 | 직접 핀과 같은 원리다. 장소마다 탭해야 해서 총무에게 번거롭다 | 고정한 장소의 재조회 100% | M |
| 지도 SDK의 POI 탭 | **지금은 불가** | 구글 네이티브 SDK는 POI 탭에서 이름·place ID·좌표를 준다([Android POI](https://developers.google.com/maps/documentation/android-sdk/poi)). 그러나 `google_maps_flutter 2.12.3`에는 콜백이 없다(pub 캐시 소스 확인). 추가 PR([flutter/packages#11872](https://github.com/flutter/packages/pull/11872))은 열려 있는 것으로 보인다(병합 여부 미확인). `kakao_map_sdk 1.3.1`의 `onPoiClick`은 앱이 올린 라벨에만 온다 | Nearby Search 대체 시 $0.16/여행 | L(네이티브 채널) |
| 공급자 공유 URL·딥링크 | 가능(이미 씀) | 구글 Maps URLs는 키가 필요 없다: "You don't need a Google API key to use Maps URLs"([문서](https://developers.google.com/maps/documentation/urls/get-started)). `lib/services/service_navigation.dart:102-147` | 상세 조회 일부 | — |
| "링크 우선" 표시: 한도 초과·오프라인이면 제목(사용자 입력) + 링크만 | 가능 | 저장값만으로 그린다 | 상한 이후 비용 0 | S |
| OSM(Nominatim 공개 서버)로 장소 검색 | **불가에 가까움** | 초당 1회(앱 전체 합계), 자동완성 금지, "Apps must make sure that they can switch the service at our request at any time … without requiring a software update"([정책](https://operations.osmfoundation.org/policies/nominatim/)) | — | — |
| Photon 공개 서버 | 조건부 | "please be fair - extensive usage will be throttled", 가용성 보장 없음([photon.komoot.io](https://photon.komoot.io/)) | 해외 검색 일부 | M |
| Overpass 공개 서버 | **불가** | 위키가 상용 앱 사용을 사용 정책 위반으로 본다([Overpass API](https://wiki.openstreetmap.org/wiki/Overpass_API)) | — | — |

- **OSM의 장점은 저장이다.** ODbL은 출처를 표시하면 이름·좌표를 무기한 저장할 수 있다([저작권 안내](https://www.openstreetmap.org/copyright)). 재조회가 필요 없다.
- **단점은 품질이다.** 국내 음식점·카페는 OSM에 거의 없다(추정, 수치 미확인). 국내 검색을 대체할 수 없다. 해외도 역·공항·관광지 수준이다.
- **현재 코드의 Nominatim 문제:** 호스트가 코드에 고정돼 있다(`service_search.dart:233`). 정책은 앱 업데이트 없이 서비스를 바꿀 수 있어야 한다고 요구한다. 비용 문제는 아니지만 차단 위험이다.

### 3-5. 서버 프록시 캐시

판정: **비용 절감 수단으로는 불가. 하지 않는다.**

- **구글:** 서버를 둬도 캐시할 수 있는 것이 같다(ID, 좌표 30일). 상호·주소를 서버에 모아 여러 사용자에게 주는 것은 3.2.3(a) "store, reshare, or rehost"에 해당한다. 가능한 것은 place ID별 30일 좌표 공유 캐시뿐이고, 줄어드는 것은 가장 싼 Essentials 호출이다.
- **카카오:** 서버에 저장해 다른 사용자에게 주면 약관 제11조 ③ "타인에게 제공"에 걸린다.
- **서버가 주는 것:** API 키 숨기기, 사용자별 호출 제한이다. 지금 규모에서는 콘솔의 키 제한(패키지·번들 ID, API 제한)과 일일 할당량으로 대신할 수 있다. 서버 고정비가 API 비용보다 커진다.

## 4. 내 권고 (순서대로)

1. **콘솔 확인 (코드 0줄)**
   - 카카오: 이 앱에 [카카오맵 무료 쿼터] 뱃지가 있는지 본다. 없으면 국내 여행 1건에 약 300~780원이 든다(추정).
   - 구글: 메서드별 일일 할당량을 **161건 이하**로 건다(SearchText, SearchNearby, GetPlace 각각). 31일 × 161 = 4,991건으로 Pro 무료 5,000건 안이다. 이렇게 하면 구글 청구액이 구조적으로 $0다. 할당량은 [콘솔에서 조정](https://developers.google.com/maps/documentation/places/web-service/quotas)한다. GetPlace 할당량은 Essentials·Pro를 구분하지 않으므로 Pro 기준으로 잡는다.
2. **구글 장소도 검색어를 저장하고 목록 제목에 쓴다(3-1 ①).** 해외 최대 비용원을 없앤다. S.
3. **카카오 재조회를 처음 검색과 같은 조건으로 바꾸고, 못 찾은 결과를 세션에 기억한다(3-1 ②).** 비용보다 "다시 연결" 오표시를 막는 효과가 크다. S.
4. **카카오 한도 초과 응답(400, `-10`)을 한도 초과로 처리한다.** 실제 응답을 먼저 확인한다. S.
5. **구글 검색을 Autocomplete로 바꿀지는 해외를 열 때 정한다(3-2 ③).** 품질을 잃으므로 실제 검색어를 본 뒤 결정한다. M.
6. **하지 않는다:** 서버 프록시, OSM 전환, 세션 토큰, 검색 결과 좌표의 "사용자 확정" 저장.
7. **물어보고 정한다:** 카카오 기기 내 단기 캐시(데브톡), Geocoding 6.3.2 영구 캐시(구글).

1~4만 해도 국내는 0원, 해외는 여행 1건 약 $3.6 → 약 $1.7(추정)이고, 할당량 상한 덕분에 청구액은 $0로 묶인다.

## 5. 확인하지 못한 것

- 카카오 한도 초과 시 실제 HTTP 상태(문서는 400/`-10`). 카테고리 검색의 초과 요금(요금표에 없음).
- 카카오맵 API에 로컬 결과 저장을 따로 제한하는 조항이 있는지. 찾은 것은 운영정책 제5조와 약관 제11조 ③뿐이다.
- 구글이 메모리 내 보관 시간을 제한하는지. Geocoding 6.3.2의 ⓑ 조건 해석.
- 세션 가격 문서의 "Pro 이상으로 끝나면 Enterprise + Atmosphere 과금" 문장이 Web Service에도 그대로 적용되는지. 문서에는 그렇게 적혀 있으나 청구서로 확인하지 않았다.
- `google_maps_flutter` POI 탭 PR의 병합 여부. Places UI Kit의 Flutter 사용 가능 여부와 SKU 대응.
- 1-3의 세션 수·검색 횟수·이름 없이 담는 비율은 모두 가정이다. 실사용 기록이 없다.
- 3-1 ②의 "20km 밖 장소를 못 찾는다"는 코드로만 확인했다. 실행해 재현하지 않았다.
