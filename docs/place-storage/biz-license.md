# 상용 라이선스·제휴로 장소 데이터 저장 권한 얻기 (2026-12-10 조사)

담당 범위: 카카오, Google Maps Platform, 네이버 클라우드(Maps·NAVER API HUB), Mapbox, HERE, TomTom, Foursquare.
근거 표기: **[원문]** 약관·공식 문서를 직접 읽음 / **[공식-2차]** 공식 문서지만 검색 요약으로만 확인 / **[포럼]** DevTalk·포럼·GitHub 이슈 / **[블로그·3자]** 비교 사이트·블로그. 법률 자문이 아니다.

## 1. 한 줄 결론

- **카카오·구글·네이버(한국 POI의 사실상 전부)는 공개 요금제나 유료 쿼터로 저장 권한이 생기지 않는다.** 약관상 남은 길은 "사전 승낙"(카카오·네이버)이나 "custom licensing"(구글)을 개별 협상하는 것뿐이고, 공개된 가격이나 성사 사례는 찾지 못했다.
- **저장을 공식 상품으로 파는 곳은 Mapbox(Permanent Geocoding)와 HERE(Permanent Geocoding 애드온)다.** 둘 다 **주소↔좌표 지오코딩** 상품이다. POI(상호명) 검색 결과를 영구 저장하게 해 준다는 문구는 확인하지 못했다. 한국 주소 커버리지도 약하다.
- **POI를 저장할 수 있는 현실적인 소스는 Foursquare다.** fsq_id는 무기한 저장할 수 있고, 나머지 필드는 30일 안에 갱신하면 된다(Places API). 오픈 데이터셋인 FSQ OS Places는 Apache 2.0이라 저장과 상용 이용이 가능하다. 다만 한국 POI 품질은 확인하지 못했다.

## 2. 비교표

| 제공자 | 저장 허용 여부(기본 약관) | 돈·계약으로 풀리는가 | 가격 구조 | 문의 창구 | 근거 |
|---|---|---|---|---|---|
| **카카오 로컬(카카오맵 REST)** | ✗ 캐시는 "사용자 환경 개선" 목적에 한해, 최신 상태를 유지할 때만 허용(운영정책 5조 20호). 복사·복제는 "카카오의 사전 승낙 없이" 금지(5조 30호, 이용약관 11조 3항). 장소 ID·URL만 저장 가능 | **유료 쿼터로는 안 풀린다.** 유료 관련 예외는 "일일 제공량을 초과하여 서비스할 수 있음"(5조 31호) 하나뿐이다. "사전 승낙" 문구로 보아 개별 승낙은 이론상 가능하지만 공개 절차·사례는 없다 | 키워드·카테고리 장소 검색 무료 일 100,000건, 초과분 건당 2원 | kakao 제휴안내 https://with.kakao.com (운영정책 15조가 링크함, 열어 보지 못함), DevTalk 지도 게시판 https://devtalk.kakao.com/c/map-api/101, 카카오맵 서비스 문의 maps@kakaocorp.com (앱스토어 정보, B2B 창구로 명시되지는 않음) | [원문] https://developers.kakao.com/terms/ko/site-policies , https://developers.kakao.com/terms/ko/site-terms , https://developers.kakao.com/docs/ko/getting-started/quota ; [포럼] DevTalk(브리프 참조) |
| **Google Places** | ✗ 상호명·주소·리뷰 저장 금지(ToS 3.2.3(a)(iii)). place_id만 무기한 저장 가능. 위경도는 30일 캐시 | **공식 경로는 "contact Sales if your use case requires custom licensing"뿐이다.** ToS 3.2.3(b)는 캐시 예외를 Service Specific Terms에만 둔다. Order Form으로 캐시 조건이 바뀐다는 문구는 찾지 못했다. 2018년판 ToS에는 "may decline your request, or condition acceptance on … additional terms and/or charges"라고 되어 있었다 | Place Details(New): IDs Only 무료·무제한 / Essentials 10k 무료 후 $5/1k / Pro 5k 무료 후 $17/1k / Enterprise 1k 무료 후 $20/1k | https://mapsplatform.google.com/contact-us/ | [원문] https://cloud.google.com/maps-platform/terms , https://developers.google.com/maps/documentation/places/web-service/policies , https://developers.google.com/maps/billing-and-pricing/pricing ; [공식-2차] 2018 ToS https://developers.google.com/maps/terms-20180207 |
| **네이버 API HUB(검색 API 등)** | ✗ "무단으로 복제, 저장(캐시 행위 포함), 가공, 배포" 금지(7.3③). 예시로 "네이버 지역정보를 수집하여 별도 데이터베이스로 관리하며 이용하는 행위"를 든다 | "본 약관에서 허용한 범위를 넘어서서 **무단으로**"라는 표현만 있다. 별도 허락 절차는 명시돼 있지 않다. 5.2조: "API 서비스 제공은 어떠한 경우에도 … 제휴 관계의 성립을 의미하지 않습니다" | API HUB 구독제. 구체 가격은 미확인 | NCP 콘솔·영업 문의(구체 창구 미확인) | [원문] NAVER API 서비스 이용약관(API HUB, 2026-06-25 시행) PDF https://xv-ncloud.pstatic.net/images/provision/NAVER_API_%C3%AC%C2%84%C2%9C%C3%AB%C2%B9%C2%84%C3%AC%C2%8A%C2%A4_%C3%AC%C2%9D%C2%B4%C3%AC%C2%9A%C2%A9%C3%AC%C2%95%C2%BD%C3%AA%C2%B4%C2%80_APIHUB_%C3%AC%C2%B5%C2%9C%C3%AC%C2%A2%C2%85_260624_KR_clean_1782291589723.pdf (pdftotext로 추출) |
| **네이버 클라우드 Maps(Geocoding 등)** | ✗(2차 근거) "모든 Maps API 결과 데이터는 값을 리턴 받는 즉시 1회 자신의 서비스에서 사용하는 것만 허용". Maps 약관(2025-03-20 시행) 7조 ⑨·⑪ 인용 | 사전 동의 시 예외 가능성이 언급됐다는 2차 정보만 있다. **원문은 확인하지 못했다** | Geocoding Client ID당 월 3,000,000건 한도(요금표 검색 요약) | NCP 영업 문의 | [포럼] GitHub 이슈 https://github.com/woowacourse-teams/2026-jachwi-sunbae/issues/250 ; 원문 https://www.ncloud.com/policy/terms/maps 는 목록 페이지만 열려서 **본문 미확인** |
| **Mapbox** | 기본(temporary) 결과는 저장·캐시 불가. **Permanent Geocoding(`permanent=true`)은 저장 허용** | **된다(공개 상품).** 대신 Geocoding v6는 POI를 반환하지 않는다(POI는 Search Box API). Search Box POI 결과를 저장할 수 있다는 문구는 찾지 못했다. 3자 정보로는 영구 결과를 재배포·서브라이선스할 수 없다 | Permanent는 무료 구간 없음. 약 $5/1k(50만 건까지), 이후 약 $4/1k, 대량은 영업 협의 — **3자 수치라 mapbox.com/pricing에서 재확인 필요** | Mapbox Sales(mapbox.com/contact/sales) | [공식-2차] https://docs.mapbox.com/help/dive-deeper/understand-temporary-vs-permanent-geocoding/ , https://docs.mapbox.com/api/search/geocoding/ ; [블로그·3자] https://storerocket.io/learn/mapbox-pricing , https://new.geocod.io/geocodio-vs-mapbox-geocoding-comparison/ |
| **HERE** | ✗ 출력물은 30일 넘게 캐시·저장할 수 없음(내부 테스트 예외). 일본 일부 콘텐츠는 24시간 | **Permanent Geocoding 상용 애드온이 있다.** 30일을 넘겨 지오코딩 결과를 보관할 수 있지만, 외부 공유나 재판매는 금지다. Base Plan에는 포함되지 않아 견적을 받아야 한다. Discover·Browse(POI 검색) 결과도 포함되는지는 **확인하지 못했다** | 비공개("Please contact us for pricing") | https://www.here.com/get-started/pricing → Contact | [공식-2차] https://legal.here.com/terms/here-platform/terms-2020 , https://docs.here.com/here-kb/docs/permanent-geocoding-overview-licensing-and-usage-rules , https://www.here.com/get-started/pricing |
| **TomTom** | ✗ 응답에 cache-control 헤더가 있을 때 그 max-age까지만 캐시 가능(조항 11.4). 여러 사용자에게 공유하는 캐시는 금지. 파생 DB 구축 금지(3자 정보). **한국 데이터는 한국 밖에서 다운로드·저장·캐시·호스팅 불가** | 공개 상품 없음. 포럼에서는 영업 문의를 안내하지만 7년 전 글이다 | 미확인 | TomTom 영업 | [공식-2차] https://developer.tomtom.com/terms-and-conditions , https://docs.tomtom.com/geocoding-api/documentation/product-information/region-specific-content ; [포럼] https://devforum.tomtom.com/t/storing-data-in-a-cache/59 |
| **Foursquare Places API** | **△ fsq_id(사진 ID, fsq_addr_id 포함)는 무기한 저장 가능.** 나머지 필드는 갱신 없이 최대 30일. 앱을 승인하지 않은 사용자 데이터는 3시간. "Powered by Foursquare" 표기 필수 | 엔터프라이즈 계약은 별도(24시간 캐시라는 옛 블로그 글이 있어 계약마다 다를 수 있음) | Pro·Premium 엔드포인트 월 사용량 기반, 엔터프라이즈는 협의. 구 v2/v3는 $18.75 CPM이라는 문서가 있다. 정확한 현행 단가는 미확인 | location.foursquare.com/pricing → Sales | [공식-2차] https://docs.foursquare.com/docs/usage-guidelines , https://foursquare.com/legal/terms/apilicenseagreement/ , https://location.foursquare.com/pricing/ |
| **Foursquare OS Places(오픈 데이터셋)** | **○ Apache 2.0, 상용 이용 가능, 저장 제한 없음(출처 표기)** | 해당 없음(무료) | 무료. Places Portal·Hugging Face·Snowflake로 받음 | Places Portal 가입 | [공식-2차] https://docs.foursquare.com/data-products/docs/fsq-places-open-source , https://docs.foursquare.com/data-products/docs/access-fsq-os-places ; [블로그·3자] 행 단위 라이선스가 다를 수 있다는 지적 https://www.safegraph.com/?p=947 , 데이터 라이선스로 Apache 2.0이 적절한지에 대한 논의 https://community.openstreetmap.org/t/foursquare-releases-100m-poi-dataset-under-apache-2-0/121883 |

## 3. 제공자별 메모

### 카카오
- 유료 전환은 **쿼터만** 늘린다. 저장 조건을 바꾸는 문구는 운영정책·쿼터 페이지·카카오맵 이용 정책 어디에도 없다 [원문].
- "사전 승낙"이 약관에 있으니 서면 승낙을 받으면 합법적으로 저장할 수 있다. 창구는 with.kakao.com(제휴안내)이 가장 공식적이다. 개인 앱 규모에서 승낙이 나올지, 대가가 얼마인지는 **모른다**. 공개 사례도 찾지 못했다(2014년 다음–KTN 장소 DB 공동 활용 협약 기사 정도만 있음, https://www.kakaocorp.com/page/detail/7421 계열 검색 결과).
- DevTalk 답변은 공식 승낙이 아니다. 제휴를 문의하려면 "필드 목록(장소명·주소·좌표), 저장 위치(사용자 기기 SQLite만, 서버 없음), 보관 기간, 갱신 주기, 백업 파일 포함 여부"를 구체적으로 적어 서면 답변을 받아 둔다.

### Google
- ToS 3.2.3(b): "Customer will not cache Google Maps Content except as expressly permitted under the Maps Service Specific Terms." [원문]
- Places 정책 페이지는 custom licensing이 필요하면 Sales에 문의하라고 하고, 기술지원은 "can't … grant exceptions"라고 적는다 [원문]. 엔터프라이즈 계약으로 상호명·주소 저장이 풀린 공개 사례는 **찾지 못했다**.
- Service Specific Terms 현행본과 EEA판은 페이지가 빈 응답으로 와서 **읽지 못했다**. EEA판에 캐시 조건이 다른지는 모른다. 이 앱의 청구지가 한국이라면 EEA판은 해당되지 않는다.
- 비용 관점: place_id 저장 + 표시할 때 Place Details Essentials 재조회가 공식 경로다. 월 10k건까지 무료, 이후 $5/1k다. 이름·주소·좌표가 어느 SKU에 들어가는지는 SKU 페이지의 필드 표를 확인해야 한다(Enterprise 트리거에 rating·opening_hours가 포함됨).

### 네이버
- **API HUB 약관 7.2③ (PDF 추출본):** "이용자는 애플리케이션 등을 제공함에 있어 그 사용자들로부터 API 서비스 이용에 대한 대가(금전, 정보 제공 등 일체의 유·무형의 대가)를 제공받아서는 안됩니다." **유료화 로드맵에서 네이버 검색 API를 쓰면 저장 문제와 별개로 충돌할 수 있다.** PDF 레이아웃 추출이라 항목 경계가 정확한지는 원문 화면에서 확인해야 한다.
- 7.3③ 저장 금지 예시에 "네이버 지역정보를 … 별도 데이터베이스로 관리"가 명시돼 있다. 카카오보다 직접적이다.
- NCP Maps(Geocoding) 약관 본문은 직접 읽지 못했다. 2차 근거상 "즉시 1회 사용"만 허용되니 **저장 목적의 대안이 될 수 없다고 보는 게 안전하다.**
- developers.naver.com은 자동 조회가 거부돼 구 오픈API 약관(검색 API 특약 2.4 임시 캐싱 예외 등)은 확인하지 못했다.

### Mapbox
- `permanent=true` 하나로 저장 가능한 결과를 받는다 [공식-2차]. 저장할 수 있는 것은 **주소/지명 → 좌표**다.
- 한국 커버리지: Mapbox 커버리지 표에서 KR은 Region·Postcode·Place·Locality·Neighborhood만 있고 **Address는 없다**(https://docs.mapbox.com/help/dive-deeper/mapbox-data/). 국내 주소 좌표용으로는 쓰기 어렵다. 해외 주소 좌표 저장에는 쓸 수 있다.
- 이 앱의 해외 흐름에 쓰는 방법: 장소는 Google로 찾아 place_id만 저장하고, 오프라인용 좌표는 "사용자가 고른 주소 문자열"을 Mapbox Permanent로 다시 지오코딩해 저장한다. 다만 Google 응답의 주소를 키로 쓰는 것 자체가 Google 콘텐츠를 사용하는 행위다. 문자열을 저장하지 않고 즉시 변환에만 쓰더라도 Google ToS 3.2.3(e)("display or use Places content on a non-Google Map")와 겹치는지는 **판단을 보류한다**. 법률 검토가 필요하다.

### HERE
- 기본 30일 제한이 있고, 유료 Permanent Geocoding 애드온이 있다 [공식-2차]. 가격 비공개. POI 검색까지 포함되는지는 모른다. 한국 커버리지와 품질은 조사하지 않았다.

### TomTom
- 저장이 사실상 불가하다. 한국 데이터는 한국 밖 저장도 금지다. **이 앱에는 맞지 않는다.**

### Foursquare
- Places API: fsq_id를 무기한 저장하고, 이름·좌표는 30일 안에 갱신하는 구조다. Google(place_id 무기한, 좌표 30일)과 비슷하지만, **이름·주소도 30일 캐시가 허용된다**는 점이 Google(상호명·주소 저장 금지)보다 유리하다 [공식-2차. 현행 EULA 원문으로 재확인 필요].
- OS Places: 저장에 제한이 없다. 기기 안에 지역별 POI 팩을 넣어 오프라인 검색에 쓸 수 있다. 한국·해외 도시의 POI 밀도와 한글 이름 품질은 **확인하지 못했다**. 실제 다운로드 후 서울·도쿄·파리 샘플로 검증해야 한다.

## 4. 이 앱(국내 + 해외 여행 일정, 기기 SQLite, 오프라인 열람)에 맞는 조합 추천

| 단계 | 국내 | 해외 | 비용 | 메모 |
|---|---|---|---|---|
| **A. 지금(무료 개인 앱)** | 카카오 검색은 실시간으로만 쓴다. 저장은 카카오 장소 ID·URL + **사용자가 입력하거나 수정한 이름** + **기기에서 사용자가 핀으로 찍은 좌표**(또는 공공 주소 API 좌표) | Google place_id + 사용자 메모. 좌표는 30일 캐시 후 갱신. 오프라인 대비로 **Foursquare OS Places나 Mapbox Permanent 좌표**를 병행 저장하는 방안 검토 | 카카오 무료 쿼터, Google IDs Only 무료 + Essentials 월 10k 무료 | 계약이 필요 없다. 기술 우회책은 다른 담당의 결과를 참고 |
| **B. 사용자 증가(광고·유료화 직전)** | 카카오 제휴안내(with.kakao.com)에 **저장 승낙을 서면으로 문의**. 거절되면 A 방식 유지 | Foursquare Places API로 해외 검색을 옮기는 안 검토(이름·좌표 30일 캐시 + fsq_id 무기한 → 오프라인 30일 보장). Google 지도 위에 비구글 POI를 표시하는 것은 Google ToS상 문제 없음(반대 방향만 금지) | Foursquare 사용량 과금(견적 필요) | 유료화하면 **네이버 API HUB 약관의 '사용자 대가 수령 금지' 조항** 때문에 네이버 검색 API는 쓰지 않는 게 안전 |
| **C. 유료·확장** | 카카오 승낙이 안 나오면 공공·오픈 데이터로 자체 POI DB 구축(TourAPI·도로명주소 DB·OSM — 다른 담당 범위) | Google Sales에 custom licensing 문의(성사 가능성·가격 모름), 또는 Foursquare 엔터프라이즈 계약 | 협상 | 승낙·계약 내용은 반드시 서면으로 남긴다 |

**추천 조합(요약):** 국내는 카카오 실시간 검색 + 사용자 생성 데이터(이름·핀 좌표) + 장소 ID·URL. 해외는 Google place_id 재조회를 기본으로 하고, 오프라인 좌표·이름이 꼭 필요하면 **Foursquare(API 30일 캐시 또는 OS Places 무제한)**를 보조로 붙인다. Mapbox·HERE의 Permanent는 "주소 → 좌표" 저장용이라 POI 앱의 핵심 문제(상호명 저장)를 풀지 못하고, 한국 주소도 약해서 후순위다. 카카오 제휴 문의는 비용이 거의 들지 않으니 B 단계에서 넣어 볼 만하다.

## 5. 모르는 것 / 확인하지 못한 것
- 카카오·구글·네이버가 개인·소규모 앱에 저장 승낙이나 custom licensing을 내준 사례와 가격: 공개 정보 없음.
- Google Service Specific Terms 현행본·EEA판 본문: 페이지 로드 실패.
- 네이버 클라우드 Maps 약관 본문(7조 ⑨·⑪): 원문 미확인, GitHub 이슈의 2차 인용만 있음. developers.naver.com 구 오픈API 약관: 접근 거부.
- Mapbox Search Box(POI) 결과의 저장 가능 여부, Permanent의 현행 단가: 공식 원문 미확인.
- HERE Permanent Geocoding에 POI 검색이 포함되는지, 가격.
- Foursquare 현행 Places API 단가, 엔터프라이즈 캐시 조건, 한국 POI 품질.
- 조사 중 Mapbox·HERE·Foursquare·TomTom 원문 페이지를 직접 여는 하위 조회 2건이 권한 분류기에 막혔다. 그래서 이 네 곳은 검색 요약([공식-2차])에만 근거한다. 결정 전에 각 원문을 사람이 직접 확인해야 한다.
