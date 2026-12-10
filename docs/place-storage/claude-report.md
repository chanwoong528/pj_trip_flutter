# pj_trip_flutter 장소 저장 약관 문제 해결 방안 (조사일 2026-12-10)

근거 표기: **[약관]**은 약관·공식 문서 원문, **[공식FAQ]**는 공식 FAQ·가이드, **[포럼]**은 DevTalk 담당자 답변, **[2차]**는 경쟁사 비교 글 같은 제3자 자료, **[추정]**은 내 판단이다.
조사 한계: Google 약관 페이지와 카카오 운영정책·DevTalk 원문을 직접 불러오는 도구가 이번 세션에서 차단됐다. 그래서 이 두 출처는 brief.md에 헤드가 확인해 둔 인용과 웹 검색 요약으로만 확인했다. 문구를 그대로 인용해야 하는 곳은 원문을 한 번 더 열어 봐야 한다.

---

## 0. 결론 요약

1. **해외(Google)는 약관 안에서 거의 그대로 해결된다.** `place_id`는 영구 저장, 좌표는 30일 캐시, 이름은 사용자가 쓴 라벨로 저장한다. 온라인일 때 Place Details로 이름과 주소를 다시 받아 보여 준다. 오프라인이면 30일 안의 좌표와 사용자 라벨로 일정·지도를 보여 줄 수 있다. 30일보다 먼 여행이면 출발 전에 온라인으로 한 번 열어 좌표를 갱신해야 한다.
2. **국내(카카오)는 카카오 응답을 저장하지 않는 쪽으로 설계해야 한다.** 저장하는 것은 장소 ID, place_url, 사용자 라벨, 사용자가 입력한 검색어, 그리고 카카오가 아닌 출처의 좌표(공공데이터 또는 사용자가 찍은 핀)다. 이름과 주소는 화면에 띄울 때마다 카카오에 다시 물어본다. 오프라인에서는 사용자 라벨과 공공데이터 좌표만 보인다.
3. **완전한 오프라인과 저장 자유가 사업상 중요해지면** 데이터 출처를 바꾸는 게 근본 해법이다. 후보는 Overture Places와 Foursquare OS Places(오픈 라이선스), 한국관광공사 TourAPI, Mapbox 또는 HERE의 Permanent Geocoding(유료, 주소 위주)이다. 카카오와 구글에 저장 권한을 사는 공개 프로그램은 찾지 못했다.
4. **추천:** 1단계(지금, 출시 전)에서 위 1·2번을 스키마 v3로 구현한다. 사용자가 늘면 서버 프록시와 비용 상한을 붙인다. 유료화 단계에서 자체 POI DB 도입을 검토한다(7절 로드맵).

---

## 1. 앱 목적과 니즈 (코드 확인)

- 일차별 일정(travel → trip → place), 메모와 방문 시각, 지도 번호 마커와 경로, 길찾기 링크(`service_navigation.dart`), 텍스트 공유(`service_share.dart`), 백업 JSON(`toBackupJson`)을 제공한다.
- 장소가 들어오는 길은 네 가지다.
  - 국내 키워드 검색: `searchKakao` → 이름·주소·좌표가 모두 카카오 응답이다.
  - 국내 지도 길게 누르기: `reverseGeocodeKakao` → **좌표는 사용자가 누른 지점**이고, 이름과 주소는 카카오 응답이다.
  - 해외 텍스트 검색: `searchGoogleText` → 이름·주소·좌표가 모두 Google 응답이다. 필드 마스크에 `places.id`가 없어서 **지금은 place_id를 받지도 않는다.**
  - 해외 지도 길게 누르기: `searchGoogleNearby` → Google 응답이다.
- 여행지(travel) 이름과 좌표는 Nominatim(OSM, ODbL)에서 온다. OSM 데이터는 저장해도 되지만 **앱 어디에도 OSM 출처 표기가 없다**(`grep` 결과 0건). 따로 고쳐야 한다.
- 니즈: 몇 달 뒤 여행을 미리 짜 두기(→ 데이터가 오래 남아야 한다), 해외에서 로밍이나 오프라인 상태로 일정 보기, 공유, 백업과 복원.
- 출시 상태: README의 "출시 전 확인" 체크리스트와 `release-prep` 브랜치로 보면 **아직 스토어에 배포하지 않은 것으로 보인다[추정].** 이 경우 마이그레이션 부담이 작다(6절).

---

## 2. 해외: Google Places

### 약관 근거
- [약관] https://developers.google.com/maps/documentation/places/web-service/policies
  - "The place ID ... is exempt from the caching restrictions. You can therefore store place ID values indefinitely."
  - 금지 예시: "copy and save business names, addresses, or user reviews"
  - "Store exempt identifiers such as the place ID to fetch fresh details when a user interacts with a place."
  - Places 결과를 Google 지도가 아닌 화면에 보여 줄 때는 Google 출처 표기가 필요하다. 앱 정책에는 Google Maps API를 쓴다는 사실과 Google 개인정보처리방침 참조를 넣어야 한다.
- [약관] Service Specific Terms(Places): 위경도는 "up to 30 consecutive calendar days" 동안 임시 캐시할 수 있고, 그 뒤에는 삭제해야 한다. 근거는 brief와 아카이브 판본(https://cloud.google.com/archive/maps-platform/terms/maps-service-terms-20250501)이다.
  - 주의: 검색 요약에 따르면 일부 아카이브 판본에 더 넓은 예외가 적혀 있다. 그래서 **현행 판본(https://cloud.google.com/maps-platform/terms/maps-service-terms)의 Places 절을 한 번 더 열어 보고 확정해야 한다.**
- [공식문서] Maps URLs는 API 키 없이 무료로 쓸 수 있다. `query_place_id`는 `query`와 함께 써야 한다. https://developers.google.com/maps/documentation/urls/get-started

### 설계
| 데이터 | 저장 | 비고 |
|---|---|---|
| place_id | 영구 저장 | 필드 마스크에 `places.id`를 추가한다 |
| 위경도 | `coordFetchedAt`과 함께 최대 30일 | 30일이 지나면 삭제하거나 재조회로 갱신한다 |
| displayName, formattedAddress | 저장 금지, 메모리에만 둔다 | 온라인일 때 Place Details로 받아 표시한다 |
| 사용자 라벨, 메모, 방문 시각 | 영구 저장 | 사용자 생성 데이터 |

- **화면 표시:** 온라인이면 Place Details(필드 마스크 `displayName,formattedAddress,location`)를 호출해 표시하고, 좌표 캐시를 갱신한다. 오프라인이면 사용자 라벨과 30일 안의 좌표만 보여 준다. 좌표가 만료됐으면 마커 대신 "온라인에서 다시 불러오기" 상태로 둔다.
- **몇 달 뒤 여행:** 좌표가 만료돼도 place_id와 라벨은 남는다. 여행 시작 며칠 전에 알림을 띄워 앱을 열게 하면 좌표가 다시 30일 동안 유효해진다(로컬 알림). 이 시점의 갱신 호출은 사용자 동작(앱 열기)으로 일어난다. 백그라운드에서 몰래 프리페치하면 ToS 3.2.3의 prefetch 제한에 걸릴 수 있으므로 피한다[추정].
- **길찾기와 공유:** `https://www.google.com/maps/search/?api=1&query=<라벨>&query_place_id=<id>`를 쓴다. 키가 필요 없고 무료다. 공유 텍스트에는 Google 주소 대신 라벨과 이 링크를 넣는다.
- **place_id 노후화:** Google은 오래된 ID의 주기적 갱신을 권한다. Place Details Essentials(IDs Only) 호출은 무료라서 비용 부담 없이 갱신할 수 있다[공식문서, 원문 문구는 미확인].

### 비용 (공식 가격표, 2025-03 개편 기준)
출처: https://developers.google.com/maps/billing-and-pricing/pricing. 무료 한도는 SKU별·월별이다.

| SKU | 월 무료 | 첫 구간 단가 / 1,000건 |
|---|---|---|
| Text Search Essentials (IDs Only) | 무제한 | $0 |
| Place Details Essentials (IDs Only) | 무제한 | $0 |
| Place Details Essentials | 10,000 | $5 |
| Place Details Pro | 5,000 | $17 |
| Text Search Pro (지금 검색 호출) | 5,000 | $32 |

- 한 요청에 여러 등급의 필드를 섞으면 가장 높은 SKU로 과금된다.
- `displayName`은 Pro 필드로 알고 있다. 그래서 이름을 받으면 Details 호출이 $17 구간이 된다. 좌표와 주소만 받으면 Essentials($5)다. **필드별 등급은 https://developers.google.com/maps/documentation/places/web-service/data-fields 에서 확인해야 한다.**
- 예시[추정]: MAU 1,000명이 한 달에 해외 장소 화면을 50번씩 열면 월 5만 건이다.
  - 매번 이름까지 조회하면: (50,000 − 5,000) × $17/1,000 ≈ **$765/월**
  - 세션 안에서 메모리 캐시하고, 실제로 펼친 장소만 이름을 조회해 호출을 1/5로 줄이면: 1만 건 → (10,000 − 5,000) × $17/1,000 = **$85/월**
  - 좌표만 30일마다 갱신하면 Essentials 1만 건 무료 안에 들어간다.
- 결론: **목록 화면에는 사용자 라벨을 보여 주고, 장소를 펼쳤을 때만 Details를 호출하면** 개인 앱 규모에서는 거의 무료다.

---

## 3. 국내: 카카오

### 근거
- [약관] 운영정책 https://developers.kakao.com/terms/ko/site-policies (2026-04-20 시행)
  - 제5조 제20호: 사용자 환경 개선 목적 외의 캐시, 또는 캐시 후 최신 데이터로 유지하지 않는 행위를 금지한다.
  - 제5조 제30호: 사전 승낙 없는 복사·복제·사용·제공을 금지한다.
  - (조항 번호와 시행일은 brief 기준이다. 웹 검색으로는 2017년판에 같은 취지의 문구가 있는 것만 확인했다: https://developers.kakao.com/terms/ko/site-policies-20170525)
- [공식FAQ] "로컬 API 등을 호출하여 응답받은 결과 데이터를 별도로 저장하여 사용하는 것은 허용하지 않습니다." https://devtalk.kakao.com/t/faq-api/125610
- [포럼] 담당자 답변:
  - "사용자가 직접 입력한 쿼리 외에 카카오맵 API 호출을 통해 응답받은 결과를 저장하여 반복 사용하는 것은 허용하지 않습니다." → **사용자가 입력한 검색어는 저장해도 된다는 뜻으로 읽힌다**[추정]. (https://devtalk.kakao.com/t/faq-api/125610 및 관련 글)
  - https://devtalk.kakao.com/t/api/153222
    - "로컬 API 검색 결과를 기반으로 한 좌표는 사용자가 화면에서 확인하거나 확정하는 절차를 거치더라도 별도로 저장하여 활용할 수 없습니다."
    - "좌표를 별도로 저장하지 않고, 화면 노출 시점마다 로컬 API를 실시간 호출하여 응답받은 좌표를 지도에 표시하는 방식은 허용됩니다."
    - 로컬 API 좌표를 타사 길찾기 API에 넘기는 것도 허용되지 않는다고 답했다.
  - https://devtalk.kakao.com/t/api-1/152308, https://devtalk.kakao.com/t/api-id/152228, https://devtalk.kakao.com/t/local-api/151190
    - 세션 동안만 유지하는 것은 된다. 앱을 다시 켠 뒤 불러와 쓰는 것은 안 된다.
    - 장소 ID와 URL은 카카오맵으로 연결하는 용도로 저장할 수 있다.
    - 사용자가 독립적으로 쓴 별칭과 메모는 저장할 수 있다.
    - 공공 API로 변환한 좌표와 장소 ID·URL을 함께 저장하는 것은 "가능합니다".
    - (헤드 확인분)
  - https://devtalk.kakao.com/t/api-id-1568718/152502: 카카오와 독립적으로 확보했고 저장 권한이 있는 공공데이터 좌표는 카카오맵 마커로 쓸 수 있다. 다만 제공기관의 조건을 지켜야 한다(검색 요약).
- **ID로 상세를 조회하는 공개 API는 없다**(brief, [포럼]).

### 방안 비교 (국내)
| 방안 | 약관 | 니즈 충족 | 난이도 | 비용 |
|---|---|---|---|---|
| A. 현행(이름·주소·좌표 저장) | **위반**(FAQ·포럼 명시) | 최고 | - | - |
| B. ID, URL, 사용자 라벨, 검색어 저장 + 표시할 때마다 키워드 재검색 | 준수([포럼] "실시간 호출 허용") | 온라인이면 좋음, 오프라인이면 라벨만 남고 지도 마커 없음 | 중 | 표시 1회당 1건 이상. 쿼터는 미확인 |
| C. B + 공공데이터 좌표(도로명주소 좌표 API, TourAPI) 저장 | 준수([포럼] "가능합니다") | 오프라인에서도 마커와 경로를 그림 | 중~상(주소 매칭) | 공공 API는 무료. 일일 한도는 미확인 |
| D. B + 사용자가 찍은 핀 좌표 저장 | **회색지대**. 포럼은 "단말에서 직접 취득한 좌표"는 된다고 했지만, 카카오 지도 위 탭 좌표가 여기에 해당하는지 답변을 찾지 못함(https://devtalk.kakao.com/t/sdk-poi/151294 질문은 있으나 답 미확인) | 좋음 | 하 | 0 |
| E. 국내도 Google로 통일 | Google 한국 POI 품질 문제와 한국 지도 반출 제한 때문에 비현실적[추정] | 낮음 | 중 | Google 단가 |

**추천: B + C. D는 카카오 DevTalk에 서면으로 확인받은 뒤에만 켠다.**

### B: 재조회 구현 요점
- 저장하는 값: `kakaoPlaceId`, `kakaoPlaceUrl`(`http://place.map.kakao.com/{id}`), `userQuery`(사용자가 친 검색어), `userLabel`.
- 표시할 때: `keyword.json?query=userQuery`로 다시 검색하고, 결과에서 `id == kakaoPlaceId`를 찾는다.
  - 못 찾으면 `query=userLabel`에 `x`, `y`, `radius`를 붙여 다시 검색한다. 이때 `x`, `y`는 공공 좌표를 쓴다.
  - 키워드 검색은 최대 45건(15건 × 3페이지)까지만 돌려주므로 순위가 바뀌면 놓칠 수 있다[공식문서 기억, 추정].
- 응답은 **세션 메모리 캐시에만** 둔다. 이건 "사용자 환경 개선 목적의 캐시"에 해당한다.
- 길게 누르기로 추가한 장소는 ID가 없다. 주소는 저장하지 않고, 펼칠 때 `coord2address`로 다시 받는다.
- 길찾기는 `https://map.kakao.com/link/to/{placeId}`를 쓴다. 장소 ID를 받는 형식이 있다고 알고 있지만 **공식 문서는 미확인**이다. 확인 전에는 `link/to/라벨,위도,경도`를 쓰되, 위도·경도는 공공 좌표 또는 사용자 핀 좌표만 넣는다(카카오 좌표를 외부 링크로 넘기지 않는다).
- **쿼터:** 카카오맵 API는 2026-07-21부터 무료 제공량 방식이 바뀌었다는 공지가 있다(https://www.kakaocorp.com/page/detail/8159, https://developers.kakao.com/docs/latest/ko/getting-started/quota). 로컬 키워드 검색의 현재 무료 건수와 초과 단가는 **확인하지 못했다.** 콘솔에서 확인해야 한다. 초과분은 유료 사용 설정(비즈월렛)으로 쓸 수 있다고 FAQ에 나온다.

### C: 공공 좌표
| 출처 | 라이선스·조건 | 좌표 | 쓸모 |
|---|---|---|---|
| 한국관광공사 TourAPI (https://www.data.go.kr/data/15101578/openapi.do) | "이용허락범위 제한 없음"[공식]. 사진은 공공누리 1·3유형, CI·BI 사용 금지 | WGS84 `mapx`/`mapy` | 관광지·음식점·숙박은 잘 맞는다. 일반 카페나 동네 가게는 빠짐이 많다[추정]. 트래픽 한도는 미확인 |
| 행안부 도로명주소 API (business.juso.go.kr) | 페이지 로딩 실패로 **미확인**. data.go.kr의 도로명주소 DB는 "이용허락범위 제한 없음, 무료". 건물 좌표가 든 내비게이션용DB는 **이용목적 심사**가 필요하다(https://www.data.go.kr/data/15050417/fileData.do 계열) | 좌표제공 API의 좌표계는 미확인(UTM-K일 가능성이 있어 변환이 필요할 수 있음[추정]) | 주소가 있으면 건물 단위 좌표를 얻는다 |
| V-World 지오코더 (https://www.vworld.kr/dev/v4dv_geocoderguide2_s001.do) | [약관] "별도의 저장장치나 데이터베이스에 저장할 수 없습니다", 키가 도메인에 묶임 | - | **제외** |

- 흐름: 사용자가 카카오 결과를 고른다 → 응답의 도로명주소를 **메모리에서만** 도로명주소 좌표 API에 넘긴다 → 돌려받은 공공 좌표를 저장한다(`coordSource='public'`). [포럼]은 이 방식을 "가능합니다"라고 답했다.
- 공공 API 결과는 건물 중심 좌표다. 공원이나 산 같은 넓은 장소는 몇백 m 어긋날 수 있다[추정]. 실패하면 D(사용자 핀) 또는 "좌표 없음, 온라인에서만 표시"로 둔다.
- 공공데이터포털 정책에 따르면 제3자 권리가 들어간 데이터는 따로 허락이 필요하다. TourAPI 이미지 사용 시 유형별 조건을 지켜야 한다(https://www.data.go.kr/ugs/selectPortalPolicyView.do).

---

## 4. 사용자 생성 데이터 UX

- 저장 시트에 **"내가 부를 이름"** 필드를 둔다. 사용자가 이 필드를 직접 채우면 저장 가능한 별칭이 된다([포럼] "사용자가 독립적으로 작성한 별칭").
- **API 이름을 기본값으로 미리 채워 두고 그대로 저장하는 것은 회색지대다.** 카카오 [포럼]은 "API 응답을 사용자에게 확인받거나 일부 수정하게 해도 저장 가능한 정보가 되지 않는다"고 답했다. 그래서 다음처럼 설계하는 게 안전하다.
  - 필드는 비워 두고, API 이름은 placeholder 회색 글씨로만 보여 준다.
  - 사용자가 비워 둔 채 저장하면 `userLabel=null`로 저장한다. 온라인에서는 API 이름을 실시간으로 보여 주고, 오프라인에서는 "장소 1"처럼 일차 번호로 표시한다.
  - 메모, 방문 시각, 카테고리 아이콘(사용자가 고름)은 자유롭게 저장한다.
- **핀 직접 찍기:** 해외는 사용자가 누른 좌표가 사용자 데이터라서 저장할 수 있다고 본다[추정]. Google 약관은 Google 콘텐츠의 저장을 제한할 뿐이고, 사용자가 탭한 위치는 Google 콘텐츠가 아니다. 다만 그 지점의 Nearby 결과(이름·좌표)는 Google 콘텐츠다. 국내는 3절 D처럼 서면 확인이 필요하다.
- 출처 표기: OSM(여행지), Google(Places 결과 목록), "카카오맵 오픈 API"를 앱 정보 화면이나 검색 화면에 넣는다. 카카오 표기는 [포럼]에서 안내한 문구다.

---

## 5. 백업 JSON

| 필드 | 넣어도 되나 | 근거 |
|---|---|---|
| userLabel, memo, visitTime, 일정 구조 | 된다 | 사용자 데이터 |
| Google place_id | 된다 | [약관] 영구 저장 예외 |
| Google 좌표 | **넣지 않는 것을 권한다.** 넣으려면 `fetchedAt`을 함께 넣고, 복원할 때 30일이 지났으면 버린다 | [약관] 30일. 파일로 기기 밖에 나가면 삭제 의무를 지키기 어렵다[추정] |
| Google 이름, 주소 | 안 된다 | [약관] 금지 예시 |
| Kakao 장소 ID, place_url | 된다 | [포럼] 연결 용도 저장 허용 |
| 사용자 검색어 | 된다 | [포럼] |
| Kakao 이름, 주소, 좌표 | 안 된다 | [공식FAQ], [포럼] |
| 공공 좌표 | 된다 | 이용허락범위 제한 없음. `coordSource`를 함께 넣는다 |
| 사용자 핀 좌표 | 해외는 된다. 국내는 확인 후 | 3절 D |
| 여행지(Nominatim) 이름·좌표 | 된다 | ODbL. 개인 백업은 재배포가 아니어서 share-alike 부담이 작다[추정] |

- 백업 형식에 `version: 3`을 넣는다. 예전 백업(`placeName`, `lat`, `lng`, `placeAddress`)을 복원할 때는 6절과 같은 규칙으로 변환한다.
- **공유 텍스트**(`buildItineraryText`)도 같은 원칙을 따른다. 사용자 라벨과 지도 링크를 넣고, API 주소는 빼거나 온라인에서 방금 받은 값만 넣는다. 사용자가 공유 버튼을 눌러 화면에 보이는 정보를 보내는 것이 "제공"에 해당하는지는 **미확인**이다.

---

## 6. 스키마와 마이그레이션

### v3 `place` 테이블 (제안)
`provider`('kakao'|'google'|'user'), `providerPlaceId`, `providerUrl`, `userQuery`, `userLabel`, `lat`, `lng`(nullable), `coordSource`('public'|'user'|'google_cache'), `coordFetchedAt`, `memo`, `visitTime`, `placeOrder`.
`placeName`과 `placeAddress` 열은 삭제하거나 비운다.

### 기존 행 처리
기존 행에는 제공자 ID가 없다. 이름·주소·좌표가 모두 API 응답에서 왔다.

1. **아직 배포 전이면(추정): 가장 간단하고 깨끗하다.** v3 마이그레이션에서 기존 행을 지우거나, 개발자 본인 데이터만 아래 2번으로 변환한다.
2. 배포 후라면 첫 실행 때 온라인에서 한 번 복구를 시도한다.
   - 해외: Text Search Essentials (IDs Only)(무료)에 `textQuery=placeName`과 좌표 근처 locationBias를 넣어 place_id를 찾는다. 그다음 `lat`, `lng`를 `coordFetchedAt=now`의 30일 캐시로 바꾸고, `placeName`과 `placeAddress`는 지운다.
   - 국내: `keyword.json?query=placeName&x&y&radius=100`으로 장소 ID와 URL을 찾고, 공공 좌표로 바꾼 뒤 이름·주소·좌표를 지운다.
   - 복구에 실패한 행은 "다시 검색해 주세요" 상태로 둔다(좌표 null, 라벨 없음, 메모·시각은 유지).
   - 기존 `placeName`을 그대로 `userLabel`로 옮기는 것은 **API 데이터를 사용자 데이터로 바꿔 부르는 것일 뿐이라 권하지 않는다.**
3. 오프라인 사용자: 복구는 온라인이 될 때까지 미룬다. 그 사이에는 기존 데이터를 계속 보여 주게 된다. 짧은 유예 기간(예: 30일) 뒤에는 지운다[추정, 약관상 유예 근거는 없음].
4. 옛 형식 백업을 복원할 때도 2번과 같은 규칙으로 변환한다.

---

## 7. 대안 데이터 소스와 비즈니스 해법

### 7-1. 상용 라이선스와 제휴
| 회사 | 저장 권한을 살 수 있나 | 근거 | 창구와 비용 |
|---|---|---|---|
| 카카오 | **공개 프로그램 없음.** FAQ가 저장 불허를 명시하고, 제휴는 쿼터 상향 맥락에서만 언급된다(비즈 앱에 한해 제휴 검토) | [공식FAQ] https://devtalk.kakao.com/t/faq-api/125610 | DevTalk와 제휴 문의(https://devtalk.kakao.com/t/topic/123769 참고). 저장 허용 사례는 찾지 못했다. **미확인** |
| Google | 공개된 저장 라이선스 없음. 엔터프라이즈 계약으로 협상할 여지가 있는지는 근거를 찾지 못함 | - | Google Maps Platform 영업 또는 파트너. **미확인** |
| 네이버 클라우드 Maps | Geocoding과 Reverse Geocoding은 대표 계정 기준 월 300만 건 무료(https://www.ncloud.com/support/faq/all/948 계열). **저장 조항은 찾지 못함.** POI 키워드 검색 상품이 NCP Maps에 있는지도 미확인(developers.naver.com의 지역 검색은 결과 수가 적다[추정]) | [공식] 요금 FAQ | NCP 영업. 저장 조건은 직접 문의해야 한다 |
| Mapbox | **Permanent Geocoding은 저장 허용**: "Permanent results are allowed to be cached and stored indefinitely". 무료 구간 없이 $5/1,000(50만 건까지). Search Box(POI 검색)는 임시 사용만 된다 | [약관] https://docs.mapbox.com/api/search/geocoding/, https://www.mapbox.com/pricing | 셀프 결제(카드 등록). 주소 지오코딩 위주라 한국 POI 품질은 미확인 |
| HERE | Permanent Geocoding 애드온 라이선스: 30일을 넘겨 보관할 수 있다. 기본 약관은 30일 제한. 내부용만 되고 재배포는 안 된다 | [공식KB] https://docs.here.com/here-kb/docs/permanent-geocoding-overview-licensing-and-usage-rules | 영업 문의. 가격 미확인. legal.here.com은 403 |
| TomTom | 응답 헤더가 허용하는 기간만 캐시할 수 있고 저장은 금지라고 한다 | [2차] https://www.geocod.io/geocoding-terms-of-use-comparison | 원문 미확인 |
| Foursquare Places API | `fsq_id`는 무제한 캐시. 다른 속성은 PAYG면 캐시 금지, 엔터프라이즈면 기기 안에서 24시간까지 | [공식] https://docs.foursquare.com/developer/reference/places-api-usage, EULA https://foursquare.com/legal/terms/apilicenseagreement | Google보다 조건이 나쁘다. 엔터프라이즈 가격은 미확인 |

### 7-2. 직접 구축하는 오픈 POI DB
| 데이터 | 라이선스 | 저장과 재배포 | 메모 |
|---|---|---|---|
| Overture Maps Places | 제공자별로 다르다. CDLA-Permissive-2.0(Meta·MS 등), Apache 2.0(Foursquare 유래), CC0(AllThePlaces) | 저장 자유, 출처 표기 | https://docs.overturemaps.org/attribution/. 한국 약 51만 건이라는 제3자 주장이 있다(https://openplacesapi.com/coverage/south-korea, [2차]). 카카오의 한국 커버리지(수백만 건 규모[추정])에 비하면 부족하다 |
| Foursquare OS Places | Apache 2.0 | 저장 자유, NOTICE 유지 | https://opensource.foursquare.com/places-notice-txt/ |
| OSM (Overpass, 덤프) | ODbL: 출처 표기. 파생 DB를 배포하면 share-alike | 저장 가능 | 공용 Nominatim은 초당 1건, 자동완성 금지, "Results must be cached"(https://operations.osmfoundation.org/policies/nominatim/). 공용 Overpass(overpass-api.de)는 앱 사용을 "strongly discouraged"하고 상업 앱은 정책 위반이라고 적어 둠(https://wiki.openstreetmap.org/wiki/Overpass_API). 한국 POI 밀도는 낮다[추정] |
| TourAPI, 도로명주소 DB | 이용허락범위 제한 없음 | 저장 가능 | 관광지와 주소. 국내 보조용 |
| Geoapify (OSM 기반 호스팅) | 약관에 저장 조항이 없고 OSM 출처 표기는 필수 | 결과가 OSM 데이터라서 ODbL에 따라 저장 가능하다고 본다[추정] | https://www.geoapify.com/terms-and-conditions. Nominatim 자동완성을 대신할 수 있다 |

- 자체 DB 구성 예[추정]: Overture, FSQ OS, TourAPI를 합쳐 서버의 검색 엔진(Postgres+PostGIS 또는 Meilisearch)에 올린다. 앱은 이름·좌표를 자유롭게 저장하고, 여행 지역 데이터를 미리 받아 두면 오프라인 검색도 된다.
  - 비용: 서버 월 수십 달러 수준에 데이터 갱신 파이프라인 인건비가 든다.
  - 약점: 국내 신규 가게와 카페 품질이 카카오보다 크게 떨어진다. 그래서 **"국내 검색은 카카오 실시간 + 저장은 ID·공공 좌표, 해외 또는 오프라인 보조는 오픈 DB"** 같은 혼합이 현실적이다.

### 7-3. 경쟁 앱 (공개 근거만)
- **Wanderlog:** 앱스토어 설명에 "plans are automatically stored offline"과 Google Maps 내보내기가 있다(https://apps.apple.com/app/id1476732439). 어떤 POI 데이터를 쓰는지, 무엇을 얼마나 오래 저장하는지는 **공개 근거를 찾지 못했다.**
- **트리플:** "235개 도시 해외여행 가이드" 같은 자체 콘텐츠를 운영한다(앱스토어). POI 출처는 공개 근거가 없다.
- **마이리얼트립, Stippl, TripIt, Google Travel:** 장소 저장 방식에 대한 공개 근거를 찾지 못했다. Google Travel은 Google 자체 서비스라 같은 비교 대상이 아니다.
- 해석[추정]: 대형 앱은 자체 콘텐츠 DB나 별도 계약으로 해결한 것으로 보이지만 확인할 수 없다. 우리 설계의 근거로 쓰지 않는다.

---

## 8. 로드맵 (앱 규모와 수익 단계별)

| 단계 | 할 일 | 비용 |
|---|---|---|
| **0. 지금, 출시 전, 무료 개인 앱** | (1) 스키마 v3, 기존 데이터 정리(6절). (2) Google: `places.id` 추가, place_id·라벨·30일 좌표, 펼칠 때 Details 조회, Maps URL 링크. (3) 카카오: ID, URL, 검색어, 라벨, 공공 좌표 저장, 실시간 재검색, 세션 캐시. (4) 백업과 공유 형식 변경. (5) OSM, Google, 카카오 출처 표기. (6) DevTalk에 "지도 탭 좌표 저장"과 "카카오 장소 ID 링크 형식"을 서면으로 질의 | Google 무료 한도 안. 카카오 무료 쿼터. 공공 API 무료 |
| **1. 사용자 수천 명, 무료** | API 키를 서버 프록시로 옮긴다(README에도 적혀 있음). 프록시에서 세션 단위 캐시, 일일 상한, 예산 알림. 카카오 비즈 앱 전환과 유료 사용 설정. Google 예산 알림. Nominatim을 Geoapify나 자체 Photon으로 교체(공용 서버 정책상 사용자 수가 "moderate"를 넘으면 안 됨) | 월 $0~수백(2절 예시). 서버 월 $10~50[추정] |
| **2. 유료화(구독)** | 오프라인 완전 지원을 유료 기능으로 삼는다면 저장할 수 있는 데이터가 필요하다. (a) Overture, FSQ OS, TourAPI 자체 DB로 해외와 관광지 오프라인 팩. (b) 주소 위주라면 Mapbox Permanent($5/1k)나 HERE Permanent(영업 문의). (c) 카카오와 제휴 협의(저장 허용은 불확실). 법무 검토로 약관 해석 확정 | 데이터 파이프라인 인건비, 라이선스 비용(미확인) |
| **3. 규모 확대** | 자체 POI DB를 주 출처로 삼고, 카카오와 Google은 검색 보조와 상세 실시간 표시용으로만 쓴다. 대형 계약 협상 | 협상에 따라 다름 |

---

## 9. 모르는 것 (확인 필요 목록)
1. Google 현행 Service Specific Terms의 Places 좌표 30일 조항 원문. `displayName` 필드의 SKU 등급.
2. 카카오 운영정책 현행 제5조 제20·30호 원문(이번 세션에서 직접 열람 실패). 로컬 키워드 검색의 2026-07 이후 무료 쿼터와 단가.
3. 카카오 지도 위 사용자 탭 좌표를 저장할 수 있는지(포럼 답변 미확인).
4. `map.kakao.com/link/to/{placeId}` 형식이 공식으로 지원되는지.
5. 도로명주소 좌표제공 API의 앱 직접 호출 가능 여부, 좌표계, 일일 한도(사이트 로딩 실패). TourAPI 트래픽 한도.
6. 네이버 클라우드 Maps 저장 조항. HERE와 TomTom 약관 원문과 가격. Foursquare 엔터프라이즈 가격.
7. 경쟁 앱의 실제 데이터 처리 방식.
8. 사용자가 누른 공유가 카카오 운영정책상 "제공"에 해당하는지.
