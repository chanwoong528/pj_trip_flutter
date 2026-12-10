# 오픈·공공 데이터로 저장 가능한 자체 장소 DB 만들기 (조사일 2026-12-10)

담당 범위: 저장해도 되는 장소 데이터를 오픈·공공 데이터로 만드는 방안. 코드는 고치지 않았다.
근거 표기: **[원문]** 약관·라이선스 원문이나 제공기관 공식 페이지, **[공식문서]** 제공기관의 문서·블로그·릴리스노트, **[2차]** 블로그·포럼·업체 마케팅, **[미확인]** 찾지 못했거나 추정.

---

## 1. 결론 요약

| 데이터 | 커버리지 | 앱 DB 영구 저장 | 상업 이용 | 표시·고지 의무 | 갱신 | 평가 |
|---|---|---|---|---|---|---|
| 소상공인 상가(상권)정보 | 국내 영업 중 상가 전체(상호·업종·주소·좌표) | 가능 | 가능 | 공공누리 미부착. 출처 표시 권장 | 분기 | **국내 식당·카페·상점의 주력 소스** |
| TourAPI (국문/영문 관광정보) | 국내 관광지·숙박·행사 등 약 26만 건 | 가능(텍스트·좌표). 사진은 유형별 조건 | 가능 | 사진: 공공누리 1유형(출처), 3유형(출처+변경금지) | 실시간 API | **국내 관광지 주력 소스** |
| 도로명주소 DB + 내비게이션용DB | 국내 건물 단위 주소와 좌표 | 가능 | 가능 | 출처 표시 권장 | 일간·월간 변동분 | 사용자 핀의 주소 표시와 주소→좌표 변환용 |
| Overture Places | 전 세계. 국내 품질은 미확인 | 가능 | 가능 | CDLA-P 2.0: 데이터를 **재배포할 때만** 라이선스 전문 첨부. Foursquare 출처 레코드는 Apache 2.0 고지 | 월간 | **해외 주력 소스** |
| Foursquare OS Places | 전 세계 1억+ | 가능 | 가능 | Apache 2.0 라이선스·NOTICE 고지, 수정 사실 표시 | 공식 "월간"이었으나 현재 주기는 미확인 | Overture에 일부 포함. 단독 사용은 선택 |
| OpenStreetMap | 전 세계. 국내 POI는 상대적으로 빈약(정량 근거 없음) | 개별 지오코딩 결과 저장은 가능. 대량 추출 DB는 ODbL 공유 의무 | 가능 | "© OpenStreetMap contributors" + 라이선스 링크 필수 | 실시간(분 단위) | 보조 소스. 혼합 시 라이선스 관리 부담 큼 |

추천: **국내 = 상가정보 + TourAPI + 주소DB, 해외 = Overture Places(CDLA 레코드 우선)를 자체 서버에 적재해 검색 API로 쓰고, 사용자가 고른 장소 레코드(이름·좌표·주소·자체 ID)만 기기 SQLite와 백업 JSON에 저장한다.** 카카오·구글은 지도 표시(타일)와 "카카오맵/구글맵에서 보기" 링크용으로만 남긴다. 자세한 내용은 6장에 있다.

---

## 2. 국내 공공데이터

### 2-1. 법적 바탕: 공공데이터법
- 공공데이터법 제3조 ④ "공공기관은 다른 법률에 특별한 규정이 있는 경우 또는 제28조 제1항 각 호의 경우를 제외하고는 공공데이터의 영리적 이용인 경우에도 이를 금지 또는 제한하여서는 아니 된다." **[원문 사본: 위키문헌]** https://ko.wikisource.org/wiki/공공데이터의_제공_및_이용_활성화에_관한_법률 — 위키문헌본이라 최신 개정 반영 여부는 법제처(https://www.law.go.kr)에서 다시 확인해야 한다.
- 공공데이터포털 정책: 저작물이 들어 있는 공공데이터에는 공공누리 유형을 붙이고, 기관이 권리를 가진 저작물은 "별도의 이용허락 없이 자유롭게 이용할 수 있도록 제공해야 한다"(공공데이터 관리지침 제8조 인용). **[원문]** https://www.data.go.kr/ugs/selectPortalPolicyView.do
- 포털이 "이용허락범위 제한 없음"으로 표시한 데이터는 영구 저장, 가공, 상업 이용, 재배포를 막는 조건이 없다는 뜻으로 읽힌다. 다만 "제한 없음"을 정의한 별도 조문은 찾지 못했다 **[미확인]**. 출처 표시는 의무로 적힌 곳을 찾지 못했지만, 앱 정보 화면에 표시하는 것이 안전하다.
- 카카오·구글 약관과 달리 **"캐시 기간"이나 "최신 상태 유지 의무" 같은 조건은 찾지 못했다.**

### 2-2. 소상공인시장진흥공단 상가(상권)정보
- 내용: "영업 중인 전국 상가업소 데이터 (상호명, 업종코드, 업종명, 지번주소, 도로명주소, 경도, 위도 등)". 업종분류는 대분류 10, 중분류 75, 소분류 247개다. **[원문]** https://www.data.go.kr/data/15083033/fileData.do , 카탈로그 JSON https://www.data.go.kr/catalog/15083033/fileData.json
- 라이선스: "이용허락범위 제한 없음", 무료, CSV. **[원문]**
- 갱신: "업데이트 주기: 분기". 최신 파일명은 `_20260930`이다. **[원문]**
- 출처는 국세청·카드사 자료라고 한다(검색 결과에 나온 공단 안내 문구로, 원문은 열어 보지 않았다). **[2차]**
- 레코드 수와 파일 크기: **[미확인]**. 전국 수백만 건 규모로 알려져 있지만 직접 확인하지 않았다.
- 한계: 상호 표기가 사업자등록명이라 지도앱의 대표 상호와 다를 수 있다. 분기 갱신이라 폐업·개업 반영이 늦다. 관광지·자연명소·역은 들어 있지 않다.

### 2-3. 한국관광공사 TourAPI (국문 관광정보 서비스_GW, 영문 관광정보서비스_GW)
- 국문: "Visitkorea 홈페이지에서 제공하는 관광정보 중 **저작권 등에 구애 없이 자유롭게 활용 가능한 정보만을 선별**하여 OpenAPI를 통해서 최신정보를 제공". 15종, 약 26만 건이다. "모바일 앱 뿐만 아니라 … 다양한 매체에서 어플리케이션을 개발, 활용할 수 있으며"라고 적혀 있다. **[원문]** https://www.data.go.kr/data/15101578/openapi.do
- 라이선스: "이용허락범위 제한 없음", 무료, REST(JSON/XML), "업데이트 주기: 실시간". **[원문]** 같은 페이지
- 사진: "공공누리 1유형, 3유형 이미지 제공됨". 피사체 명예훼손 용도와 기업 CI·BI 이용은 금지된다. 이미지 API가 이미지마다 공공누리 유형을 돌려준다. **[원문]** 같은 페이지
  - 1유형: 출처 표시, 상업 이용 가능, 변경 가능. 3유형: 출처 표시, 상업 이용 가능, **변경 금지**(크롭·필터 등 2차 저작물 금지). **[원문]** https://www.mcst.go.kr/kor/s_open/kogl/koglType.jsp?pTab=03 , https://www.data.go.kr/ugs/selectPortalPolicyView.do
- 영문판(해외 사용자용 영문 명칭)도 이용허락범위 "제한 없음"이다. **[원문]** https://www.data.go.kr/data/15101753/openapi.do
- 장소 식별자로 `contentid`, 좌표로 `mapx/mapy`(WGS84)를 준다. 이 값들을 영구 저장해도 막는 조건을 찾지 못했다.
- "관광정보 동기화 목록정보" 기능이 있어 서버 DB를 증분 갱신할 수 있다. **[원문]** 같은 페이지 기능 목록
- 트래픽: 개발계정 1,000건/일, 운영계정은 활용사례를 등록한 뒤 증설을 신청한다. 이 수치는 TourAPI 계열 다른 API 페이지에 나온 값이고, 국문 관광정보 서비스 자체의 수치는 확인하지 못했다. **[원문, 다른 API 기준]** https://www.data.go.kr/data/15151868/openapi.do
- api.visitkorea.or.kr 자체 이용약관(출처 표시 문구 등)은 SPA라 읽지 못했다 **[미확인]**. 블로그에는 "상업적 활용 가능, 출처를 밝히고 원본을 임의로 바꾸지 않는 것이 원칙"이라는 설명이 있다. **[2차]** https://studygov.kr/blog/13071-tourism-info-service/

### 2-4. 행정안전부 도로명주소 DB와 좌표
- 주소DB_일간: 약 600만 건, "이용허락범위 제한 없음", 무료. 변동분을 제공해 최신 상태를 유지할 수 있다. **[원문]** https://www.data.go.kr/data/15050417/fileData.do
- 내비게이션용DB_월간: "건물단위 도로명주소 정보 및 좌표정보(건물중심점, 주출입구, 보조출입구)". 이용허락범위는 "제한 없음"이다. 다만 "도로명주소법 시행령 제46조 및 동법 시행규칙 제53조에 따라 별도 신청서를 작성하고, 소관 자치단체 또는 행안부의 **이용목적 심사**를 거쳐야만 제공"된다. **[원문]** https://www.data.go.kr/catalog/15050419/fileData.json
- 용도: (a) 사용자가 지도를 탭한 좌표를 서버에서 가까운 건물 주소로 바꾸는 역지오코딩, (b) 주소 문자열을 좌표로 바꾸는 지오코딩. 둘 다 결과를 영구 저장할 수 있다.
- juso.go.kr의 좌표 API(검색 API·좌표제공 API) 약관과 일일 한도는 페이지가 응답하지 않아 확인하지 못했다 **[미확인]**. 심사 통과 조건도 미확인이므로 행안부 주소생활공간과(044-205-3564, 포털 표기)에 문의해야 한다.
- "위치정보요약DB"라는 이름의 데이터셋은 포털 검색에서 찾지 못했다. 좌표가 들어 있는 자료로는 내비게이션용DB가 가장 가깝다.

---

## 3. 해외(및 국내 보조) 오픈데이터

### 3-1. Overture Maps Places
- 라이선스: "The theme is published under the CDLA Permissive 2.0 and Apache 2.0 licenses. It contains no OpenStreetMap data and carries none of the share-alike obligations of the Open Database License (ODbL)." **[공식문서]** https://docs.overturemaps.org/guides/places/
- 출처별 라이선스(2026년 11월 릴리스): meta 61.3M, BrightQuery 16.8M, Microsoft 5.9M, PinMeTo, Uberall 등은 CDLA-Permissive-2.0이다. **Foursquare 3.6M은 Apache-2.0, AllThePlaces 2.0M은 CC0-1.0**이다. 레코드마다 `sources[].license` 필드가 있다. **[공식문서]** 같은 페이지, https://docs.overturemaps.org/blog/2025/09/24/release-notes/
- CDLA-Permissive-2.0 원문 **[원문]** https://cdla.dev/permissive-2-0/
  - 2.1 "A Data Recipient may share Data, with or without modifications, so long as the Data Recipient makes available the text of this agreement with the shared Data."
  - 3.1 "This agreement does not impose any restriction or obligations with respect to the use, modification, or sharing of Results."
  - 정리: 저장, 가공, 상업 이용에 조건이 없다. **데이터 자체를 남에게 건넬 때만** 라이선스 전문을 함께 둔다. 앱 번들이나 백업 JSON에 원본 레코드가 들어가면 "공유"로 볼 여지가 있으니 앱의 오픈소스 라이선스 화면에 CDLA 전문을 넣는다. 비용은 거의 없다.
- 표시: "does not require text attribution or an OMF logo on maps … If you would like to credit Overture, we suggest: © Overture Maps Foundation." **[공식문서]** https://docs.overturemaps.org/attribution/
- Foursquare 출처 레코드(Apache 2.0)를 쓰거나 수정하거나 재배포하면 Apache 2.0 사본을 제공하고, 수정 사실과 날짜를 밝히고, "Copyright 2024 Foursquare Labs, Inc. All rights reserved." 고지를 유지해야 한다. CDLA만 원하면 `source = Foursquare` 레코드를 제외하면 된다. **[공식문서]** 2025-09-24 릴리스노트
- 갱신: 월간 릴리스. **GERS ID**가 릴리스가 바뀌어도 같은 장소를 가리키고, bridge 파일과 changelog로 동기화한다. 다만 2026년 7월 릴리스에서 매칭 파이프라인이 바뀌어 ID가 한 번 대량으로 바뀌었다. **[공식문서]** places guide
- `confidence`(0~1, 존재 가능성)로 품질을 거를 수 있다. **[공식문서]**
- 국내 커버리지·품질: 공식 국가별 수치는 "will be published"라고만 되어 있어 **[미확인]**. 한 업체 페이지는 한국 515,022건이라고 하지만 **[2차, 마케팅]** https://openplacesapi.com/coverage/south-korea . 상가정보와 비교하면 국내는 크게 부족할 것으로 **추정**한다. 국내 주력 소스로는 쓰지 않는다.
- 배포: AWS·Azure에 GeoParquet으로 올라 있다. 전 세계 places는 수천만 행이라 기기 번들은 비현실적이다. 서버에서 DuckDB로 필요한 국가나 bbox만 잘라 적재한다.

### 3-2. Foursquare OS Places
- 라이선스: Apache 2.0, "Copyright 2024 Foursquare Labs, Inc." **[공식문서]** https://docs.foursquare.com/data-products/docs/fsq-places-open-source
- 출시 때 "100M+ … updated monthly … available for commercial use under the Apache 2.0" **[공식문서]** https://foursquare.com/resources/blog/products/foursquare-open-source-places-a-new-foundational-dataset-for-the-geospatial-community/
- 2025-10부터 공개 S3 대신 **Places 포털 가입 → 액세스 토큰 → Iceberg 카탈로그**로 받는다. Snowflake와 HuggingFace(승인제 gated)로도 받을 수 있다. "The data remains completely free with proper attribution under our Apache 2.0 license." **[공식문서]** https://foursquare.com/resources/blog/data/evolving-fsq-open-source-places/
- 현재 실제 갱신 주기는 **[미확인]**(출시 글의 "monthly"만 있다).
- 의무: Apache 2.0 사본 제공, 수정 표시, NOTICE·저작권 고지 유지. 앱 라이선스 화면에 넣으면 된다.
- 판단: Overture가 이미 일부 Foursquare 레코드(약 360만)를 넣고 있다. 단독 사용은 국가별 커버리지 비교 후 선택한다. 국내 품질은 **[미확인]**.

### 3-3. OpenStreetMap
- 의무(ODbL, OSMF 공식 FAQ) **[공식문서]** https://osmfoundation.org/wiki/Licence_and_Legal_FAQ
  - 공개 사용(Public Use) 시 출처 표시가 필수다.
  - Derivative Database(OSM을 "adapt, modify, enhance, correct or extend"한 DB)를 남에게 제공하면 ODbL로 내야 한다(share-alike).
  - Produced Work(지도 화면, 앱 결과 표시 등)는 아무 조건으로 배포해도 되지만, 요청이 있으면 그 Produced Work에 쓴 Derivative Database나 그 생성 방법을 제공해야 한다. OSM을 수정하지 않았다면 openstreetmap.org를 안내하는 것으로 충분하다.
  - Collective Database(독립 DB들의 모음)라면 OSM 외 데이터에는 share-alike가 미치지 않는다.
- **지오코딩 가이드라인(OSMF 이사회 승인 2017-08-24)** 이 이 앱에 가장 중요하다. **[원문]** https://osmfoundation.org/wiki/Licence/Community_Guidelines/Geocoding_-_Guideline
  - "Individual Geocoding Results are insubstantial database extracts"
  - "individual Geocoding Results … may be stored and used together with other proprietary or third party data without having a share-alike impact on such other data, provided the Geocoding Results have not been aggregated to create a new database that contains the whole or a substantial part of the OSM database."
  - 체계적으로 OSM을 역추출하면 Derivative Database가 된다.
  - 정리: **사용자가 고른 장소 하나하나를 기기 DB에 저장하는 것은 허용되고 share-alike도 생기지 않는다.** 단, OSM 출처 표시는 해야 한다. 반대로 자체 서버에 OSM POI를 대량으로 적재해 다른 데이터와 섞어 가공하면 그 가공 DB는 ODbL 공유 대상이 될 수 있다. 섞지 말고 별도 레이어(Collective)로 두거나, 가공분을 ODbL로 공개할 각오를 해야 한다.
- 표시 방법: 지도 모서리나 지도 옆, 또는 앱 시작 시 스플래시·팝업에 표시한다. 접어 둘 수 있지만 '(i)'나 '정보' 메뉴에서 찾을 수 있어야 한다. "OpenStreetMap" 텍스트를 openstreetmap.org/copyright 로 링크한다. **[원문]** https://osmfoundation.org/wiki/Licence/Attribution_Guidelines
- 공용 Nominatim 서버(nominatim.openstreetmap.org)는 최대 1 req/s다. 사용자가 직접 일으킨 검색은 "사용자 수가 적당하면" 괜찮다. 앱의 주기적 요청은 bulk로 간주돼 사실상 금지되고, 식별 가능한 User-Agent가 필요하다. **유료 앱이 대량으로 쓰기에는 부적합**하므로 자체 Nominatim·Photon 서버나 상용 OSM 지오코더를 써야 한다. **[원문]** https://operations.osmfoundation.org/policies/nominatim/
- 국내 커버리지: Geofabrik South Korea 추출본은 280MB(pbf)이고 매일 갱신된다. **[공식]** https://download.geofabrik.de/asia/south-korea.html . 국내 POI 충실도를 정량 비교한 근거는 찾지 못했다 **[미확인]**. 상가정보보다 크게 부족할 것으로 추정한다.
- 갱신: 원본은 실시간이고 Geofabrik 추출본은 일 단위다.

---

## 4. 앱 탑재 방식 비교

| 방식 | 적합한 데이터 | 장점 | 단점 |
|---|---|---|---|
| A. 앱 번들(온디바이스 전체 DB) | 국내 TourAPI 관광지(26만 건)만 가능한 수준 | 완전 오프라인 검색 | 상가정보·Overture는 용량이 너무 큼. 앱 업데이트로만 갱신. 원본 레코드를 배포하므로 CDLA 전문·Apache 고지 필수 |
| B. 자체 서버 검색(권장) | 전부 | 용량 문제 없음. 분기·월간 갱신을 서버에서 처리. 여러 소스 병합과 중복 제거 가능 | 서버 운영비(소규모 VPS + PostGIS/Meilisearch·Typesense 수준으로 추정, 금액은 미확인). 오프라인 검색 불가 |
| C. 온디바이스 지역 팩 다운로드 | 여행지 도시·국가 단위 | 오프라인 검색. 필요할 때만 용량 사용 | 팩 생성 파이프라인 필요. 팩도 "공유"이므로 라이선스 고지 |
| D. 선택한 장소만 기기 저장(B·C와 함께) | 전부 | 오프라인 일정 보기 요구를 충족. 모든 소스가 영구 저장 허용 | 저장된 정보가 낡을 수 있음. 서버의 소스 ID로 재조회해 갱신 |

권장 조합: **B + D**를 기본으로 하고, 유료화 뒤 C를 추가한다.

---

## 5. 저장 스키마 제안(데이터 관점, 구현은 헤드 판단)
`ModelPlace`에 다음을 둔다.
- `source`: `user_pin` | `kr_sangga` | `kr_tour` | `kr_juso` | `overture` | `fsq` | `osm_geocode`
- `sourceId`: 상가정보 상가업소번호 / TourAPI `contentid` / Overture GERS `id` / FSQ `fsq_place_id`
- `sourceVersion`: 릴리스나 수정일(예: `2026-09-30`, Overture 릴리스 날짜)
- `license`: `KOGL/공공데이터 제한없음` | `CDLA-Permissive-2.0` | `Apache-2.0` | `CC0-1.0` | `ODbL(개별 지오코딩 결과)`
- 이름, 좌표, 주소: 위 소스에서 받은 값은 영구 저장하고 백업 JSON에도 넣는다.
- `kakaoPlaceId`/`kakaoPlaceUrl`, `googlePlaceId`: 외부 앱으로 넘기는 링크 전용. 카카오·구글 응답의 이름·좌표·주소는 저장하지 않는다(브리프의 약관 내용과 일치).

백업 JSON: 위 오픈데이터 필드는 넣어도 된다. 단 Overture·FSQ 원본 레코드를 그대로 담을 경우에 대비해 백업 파일 머리에 `licenses` 항목(CDLA 전문 URL, Apache 고지)을 둔다. 백업 파일을 다른 사람에게 공유하는 기능이 있으면 이 고지가 실제로 의미를 갖는다.

**카카오 결과를 오픈데이터와 매칭해 좌표를 갈아끼우는 방식의 주의점**: 카카오 응답(이름·주소)을 키로 써서 상가정보 레코드를 찾는 것은 응답을 "사용"하는 행위다. DevTalk에는 "공공 API로 변환한 좌표 + 장소 ID·URL 저장은 가능"이라는 답변이 있지만 이는 포럼 답변 **[2차]** 이다. 약관상 더 깨끗한 쪽은 처음부터 **자체 DB로 검색하는 것**이다. 매칭 방식을 쓰려면 카카오에 서면으로 확인받기를 권한다.

---

## 6. 추천안(규모·수익 단계별)

1. **지금(무료 개인 앱)**
   - 국내 검색을 자체 서버(상가정보 + TourAPI, 서버에서 분기·일 단위 동기화)로 바꾸거나 병행한다. 카카오 검색을 계속 쓰더라도 **저장은 사용자 핀 좌표 + 사용자가 쓴 이름 + 카카오 ID·URL**로 한정한다.
   - 사용자 핀 좌표의 주소 표시는 도로명주소 DB로 역지오코딩한다. 내비게이션용DB 신청과 심사 결과는 미확인이므로 먼저 신청한다.
   - 해외는 Overture(CDLA + CC0 레코드)의 여행지 국가만 서버에 적재해 검색한다. 구글은 지도 표시와 place_id 링크용으로만 둔다.
   - 앱 "데이터 출처·라이선스" 화면: 공공데이터포털(소상공인시장진흥공단, 한국관광공사, 행정안전부), © Overture Maps Foundation, CDLA-Permissive-2.0 전문 링크, OSM을 쓰면 © OpenStreetMap contributors 링크.
2. **사용자 증가·유료화**
   - TourAPI 운영계정을 신청한다(활용사례 등록, 트래픽 증설).
   - 오프라인 지역 팩(C)을 유료 기능 후보로 둔다. 이때 Foursquare 레코드를 넣으면 Apache 고지를 추가한다.
   - 상가정보의 분기 지연을 메우려면 사용자 신고·수정(UGC)을 자체 DB에 쌓는다. 이 데이터는 자체 소유다.
3. **OSM은 보조로만**: 개별 지오코딩 결과 저장 수준에서 쓴다. 대량 적재·가공은 ODbL 공유 의무를 검토한 뒤 결정한다.

## 7. 모르는 것(추가 확인 필요)
- api.visitkorea.or.kr TourAPI 자체 약관 원문(출처 표시 의무 문구, 국문 서비스의 정확한 트래픽 한도)
- 상가정보 전체 건수와 파일 크기, 상호명 품질
- 도로명주소 내비게이션용DB 심사 기준과 상업 앱의 통과 여부, juso.go.kr 좌표 API 한도와 약관
- Overture·FSQ·OSM의 국내 POI 건수와 품질(실측 필요: Overture GeoParquet을 DuckDB로 한국 bbox만 잘라 세어 보면 된다. 이 환경에 duckdb가 없어 직접 세지 못했다)
- FSQ OS Places 현재 갱신 주기
- 공공데이터법 조문은 위키문헌 사본으로 확인했다. 법제처 최신본으로는 확인하지 않았다
- 서버 운영비 실제 금액
