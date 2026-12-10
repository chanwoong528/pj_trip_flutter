# 여행 일정의 장소 저장과 오프라인 이용 방안

2026-12-10 조사. 한국 청구 계정의 일반 공개 조건을 기준으로 했다. 아래에서 ‘약관’은 계약·라이선스 원문, ‘정책·문서’는 제공자의 이용 지침·상품 설명, ‘담당자 답변’은 특정 설계에 대한 포럼 해석이다. 비용은 별도 표시가 없으면 데이터 취득 비용이며, 개발비와 세금은 제외했다.

**추천은 일정 한 곳을 ‘사용자가 남긴 방문 계획’으로 먼저 저장하는 것이다.** 예컨대 ‘둘째 날 11시, 부모님과 점심’은 식당 검색이 실패해도 남아야 한다. 국내에서는 TourAPI로 검색한 장소면 이름과 핀까지 저장하고, 카카오로만 찾은 식당이면 사용자 별칭과 카카오맵 링크를 남긴다. 해외에서는 독립 입력 또는 공개 라이선스 장소를 오프라인 핀으로 쓰고 Google Places는 최신 정보 확인에 쓴다. 국내외 모두 빈 별칭을 허용하고 ‘둘째 날 · 장소 3’처럼 표시하면 저장할 때마다 이름을 다시 쓰는 부담도 줄일 수 있다.

## 현재 코드에서 바뀌어야 할 동작

README와 화면·서비스를 따라가면 여행 생성의 도시 검색은 Nominatim이고, 일정에 넣는 개별 장소 검색은 카카오·Google이다. 두 데이터의 출처가 다르다. `screen_search.dart`에서 고른 후보는 `screen_map.dart`의 저장 시트를 거쳐 그대로 `addPlace`로 넘어간다. 국내 지도 길게 누르기는 누른 좌표를 카카오 역지오코딩 주소와 결합하고, 해외에서는 누른 곳 주변 100m의 Google POI를 최대 10개 찾아 하나를 고른다. 현재 길게 누르기만으로 독립 입력이 되지 않는다. `service_search.dart`의 Google 필드 마스크에는 ID도 없다.

`ModelPlace`는 좌표를 필수 double로 읽고, `TripMap`은 같은 장소 목록으로 번호 마커와 순서선을 그린다. 목록 선택은 곧바로 좌표로 카메라를 이동한다. 좌표 없는 일정을 도입할 때 목록·시간·메모·일차 이동은 유지하고, 미확정 위치에서 선을 끊고 카메라·길찾기를 비활성화해야 한다. 번호는 원래 방문 순서를 따른다. `toBackupJson()`은 이름·주소·좌표를 모두 쓰고, 홈의 `ServiceBackup`은 임시 JSON을 OS 공유 시트에 넘긴다. `service_share.dart`도 이름·주소를 문자로 내보낸다. 저장 권한과 외부 반출 권한은 양쪽 경로에서 검사해야 한다.

## 국내 방안

| 방안 | 몇 달 후·오프라인 이용 | 난이도와 비용 | 근거와 판단 |
|---|---|---|---|
| 카카오 ID·place_url + 직접 쓴 별칭·메모 | 일정 목록 보존. 주소·핀은 사라지고 연결 시 링크로 확인 | 낮음. 기존 후보에 ID·URL 전달, 링크 열기에 재검색 호출 없음 | 운영정책 제5조 20·30호와 담당자 답변. API 이름·주소·좌표는 세션 표시로 한정. 확인·부분 수정이나 매일 갱신도 영구 보관 근거가 되지 않는다. [운영정책](https://developers.kakao.com/terms/ko/site-policies), [독립 입력 답변](https://devtalk.kakao.com/t/api-1/152308), [기기 내 저장 답변](https://devtalk.kakao.com/t/local-api/151190) |
| 사용자가 원래 입력한 검색어로 실시간 조회 | 온라인에서 일치하는 ID가 나올 때만 핀과 상세 표시. 폐업·검색 순위 변경·오프라인이면 별칭과 링크 유지 | 중간. 일일 키워드 무료 10만 건은 개발자 계정 첫 활성 앱 기준, 유료 추가 쿼터 2원/건. 20곳을 하루 3회 모두 열면 사용자당 최대 60회(각 1페이지 가정). 장소 상세를 열 때만 검색하면 호출 감소 | ID 상세 API 없음. 저장한 ID와 응답 ID 일치 확인, 동명 장소로 자동 대체 금지. API 상호를 재검색어로 저장하지 않는다. 다른 지도 앱으로 카카오 응답 좌표를 전달하는 길찾기도 피한다. [담당자 답변 2~4번](https://devtalk.kakao.com/t/api-1-id/152865), [공식 쿼터·요금](https://developers.kakao.com/docs/ko/getting-started/quota) |
| 독립 입력 주소 또는 관광 POI + 카카오 링크 | 저장 허용 자료면 이름·핀·순서가 오프라인에서도 남는다. 관광공사 목록 밖의 작은 식당에는 누락 가능 | 중간. TourAPI 무료. 독립 검색 UI와 출처 필드 필요 | 카카오는 별도 확보한 주소에서 공공 API로 얻은 좌표와 ID·URL의 결합을 허용한다. 한국관광공사 국문 관광정보는 포털상 이용허락범위 제한 없음. 장소 기본 필드만 사용하고 사진은 별도 검토. **국토부 브이월드 지오코더는 공식 설명에 별도 저장장치·DB 저장 금지가 있어 제외**한다. [담당자 답변](https://devtalk.kakao.com/t/api-id/152228), [TourAPI 제공조건](https://www.data.go.kr/data/15101578/openapi.do), [국토부 제공조건](https://www.data.go.kr/data/15101106/openapi.do) |
| 사용자 직접 입력·핀 | 먼 미래의 약속 지점, 숙소 입구, POI 없는 장소까지 보존. GPS는 여행 전 원격 지정에는 부적합 | 이름·좌표 직접 입력은 낮음, 별도 핀 화면은 중간. 검색료 없음 | 빈 입력란, 사용자 보유 예약서의 주소·좌표, 현장 GPS를 지원한다. 지도 탭은 배경지도 권리가 확인된 화면에서 POI 스냅·역지오코딩 없이 임의 지점을 고르게 한다. 카카오 담당자가 허용한 단말 직접 취득 좌표와 지도 SDK가 반환한 탭 좌표는 구분한다. 검색 결과로 카메라를 이동한 뒤 같은 핀을 재확인하는 흐름의 저장 승인은 확인하지 못했다. [단말 좌표 답변](https://devtalk.kakao.com/t/api-1/152308), [지도 탭 후속 질문과 답변 범위](https://devtalk.kakao.com/t/local-api/151190) |

## 해외 Google Places

일반약관 §3.2.3, 서비스별 약관 §15.2~15.3, Places 정책을 함께 적용한다. ID는 무기한 보관 가능하고 Places 위·경도는 연속 30일까지 임시 캐시할 수 있다. 이름·주소에는 이 기간을 적용하지 않는다. 지도에 표시하는 Google 결과는 Google 지도에 표시하고, 지도 밖 목록·상세에는 Google Maps 및 해당 제공자 표시 요건을 적용한다. 여행국이 달라도 계약 기준은 청구 계정에 달려 있으므로 EEA 계정은 별도 조건을 확인한다. [일반약관](https://cloud.google.com/maps-platform/terms), [서비스별 약관](https://cloud.google.com/maps-platform/terms/maps-service-terms), [Places 정책](https://developers.google.com/maps/documentation/places/web-service/policies)

| 동작 | 필드와 비용(글로벌 공개가, 월 무료량 이후 첫 구간, USD/1천 요청) | 제품 영향 |
|---|---|---|
| 현재 Text/Nearby 검색 | 검색 필드에 places.id 추가. 현재 displayName 포함으로 각각 Pro, 각각 월 5천 무료 후 $32 | 처음 고를 때 결과를 보여 주되 ID만 일정에 연결. 검색 결과 개수와 요청 수를 구분 |
| 선택한 장소 상세 | GET /v1/places/{id}. id 단독은 IDs Only 무료. location,formattedAddress는 Essentials 월 1만 무료 후 $5. displayName을 넣으면 Pro 월 5천 무료 후 $17. 최고 필드 등급 적용 | 별칭이 있으면 필요한 위치만 요청. 최신 상호가 필요할 때 Pro. name은 리소스 이름으로 사람이 읽는 상호와 다름 |
| 좌표 30일 캐시 | 새 응답 시 취득·만료시각 기록, 같은 요청 중복 제거. 월 2만 건을 전부 Essentials로 쓰면 약 $50, 전부 Pro면 약 $255. 검색료는 별도 | 난이도 중간. 만료된 좌표 삭제, 오프라인에서 만료된 핀 숨김. 열람만으로 기한 연장 금지. 사용자 상호작용 때 새로 받아 캐시. 장기 미실행 단말에서 삭제 시점을 보장하기 어려우면 디스크 캐시 없이 시작 |

ID만으로 오프라인 장소명을 복원할 수 없다. 별칭·시간·메모는 즉시 보여 주고, 온라인에서도 ID 폐기·조회 실패 시 사용자에게 다시 연결할 선택권을 준다. 날짜가 먼 여행 전체를 자동으로 미리 조회하는 작업은 두지 않는다. [필드와 SKU](https://developers.google.com/maps/documentation/places/web-service/place-details), [요금표](https://developers.google.com/maps/billing-and-pricing/pricing), [ID 갱신 지침](https://developers.google.com/maps/documentation/places/web-service/place-id)

## 자체 POI와 상용 계약의 선택

| 공급원 | 권리·앱 적합성 | 비용·난이도·문의 |
|---|---|---|
| 행안부 주소정보·공공데이터포털 | 행안부 다운로드용 요약 DB는 도로명주소와 건물 중심·출입구 좌표를 제공한다. 자체 주소 매칭에 적합하지만 상호·층·입점 여부는 별도 자료 필요. 배포할 파일별 이용조건·좌표계를 확인한다. 포털 전체에 동일 조건을 적용하지 않는다. | 중~높음. 다운로드·변동분 반영·검색색인 비용. 한국관광공사 기본 POI를 먼저 사용하고 독립 주소가 많아지면 추가. [주소정보 다운로드](https://business.juso.go.kr/jst/jstAddressCuration), [관광정보 제공자](https://www.data.go.kr/data/15101578/openapi.do) |
| OpenStreetMap / Nominatim / Overpass | ODbL로 저장·가공·상업 이용 가능. 공개 이용 때 기여자 표시, 파생 DB를 공개 이용하면 동일 라이선스 제공 의무를 검토. 사용자 일정과 원천 POI 테이블을 분리하고 출처를 보존. Nominatim은 주소 검색, Overpass는 태그 기반 POI 추출이며 양쪽 모두 데이터 소유권을 바꾸지 않는다. | 중~높음. 라이선스료 없이 지역 추출본을 색인할 수 있으나 서버·업데이트 비용 발생. 공개 Nominatim은 앱 전체 최대 초당 1건, 자동완성 금지, 식별·캐싱·서비스 전환 필요. 공개 Overpass를 앱 전체의 상시 검색 백엔드로 쓰지 않는다. 표준 OSM 타일 대량 내려받기 금지. 오프라인 배경까지 약속하려면 자체 타일이나 허용된 타일 상품 필요. [ODbL 원문](https://opendatacommons.org/licenses/odbl/1-0/), [Nominatim](https://operations.osmfoundation.org/policies/nominatim/), [Overpass 운영 지침](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html), [타일 정책](https://operations.osmfoundation.org/policies/tiles/) |
| Overture Maps Places / Foursquare OS Places | 지역별 추출·기기 저장·백업에 적합. Overture 2026년 11월 Places는 소스별 CDLA Permissive 2.0, Apache 2.0 등 조건을 추적한다. OSM 결합 시 파생 DB 여부 재평가. FSQ OS Places는 Apache 2.0, 라이선스 사본·NOTICE·변경 표시를 배포물에 포함. 유료 Foursquare API 결과에 오픈 데이터 조건을 적용하지 않는다. | 중~높음. 오픈 배포본 라이선스료 0, 지역 추출·검색·폐점 반영 비용. 서울·도쿄 등 실제 여행지의 누락·중복부터 측정. 프리미엄 데이터는 견적. [Overture 소스별 표](https://docs.overturemaps.org/guides/places/), [FSQ 라이선스 고지](https://opensource.foursquare.com/places-notice-txt/), [API별 보관 정책 예시](https://docs.foursquare.com/developer/reference/usage-guidelines-personalization-apis), [Foursquare 문의](https://foursquare.com/contact/) |
| 카카오 / Google 상용 제휴 | 기존 커버리지·검색 UX 유지에 가장 유리. 공개 기본 계약에서는 요청한 이름·주소·좌표 전체 영구 보존과 JSON 배포 권리를 얻지 못한다. 유료 쿼터·볼륨 할인은 호출 조건이다. 예외 계약 체결 가능 여부와 금액은 미공개 | 코드 변경은 낮~중, 계약 성사 불확실. 카카오는 지도 기능 자체에 별도 과금하는 구독도 문의. [카카오 제휴](https://with.kakao.com/), [카카오 담당자 유료화 답변](https://devtalk.kakao.com/t/local-api/151190), [Google Maps 영업](https://mapsplatform.google.com/contact-us/) |
| 네이버클라우드 Maps | 주소 지오코딩은 좌표 보완용. 장소명 검색·POI DB 구매와 별개다. 기존 AI NAVER API 지도 상품 종료 후 단독 Maps 대상. 기기 영구 저장·백업 재배포 특약 공개 여부 미확인 | 중간. Geocoding 대표 계정 월 300만 건 무료, 이후 0.5원/건. 저장권 견적은 별도. [상품 전환 공지](https://www.ncloud.com/support/notice/all/2158), [요금](https://www.ncloud.com/charge/region/ko), [문의](https://www.ncloud.com/support/question) |
| Mapbox | Geocoding 영구 모드(permanent=true)는 주소 좌표 저장 가능. 공식 요금표는 자체 이용, 배포·재라이선스 제한을 명시한다. POI Search Box, 타사 지도 표시, 사용자 단말 배포·백업까지 같은 권리라고 가정할 수 없다. | 중간. 영구 모드는 무료 구간 없이 1천 건 단위 유료. 지도·백업 범위를 명시해 영업 견적. [저장 모드](https://docs.mapbox.com/help/dive-deeper/understand-temporary-vs-permanent-geocoding/), [가격·영업 안내](https://www.mapbox.com/pricing) |
| HERE / TomTom | HERE 플랫폼 표준조건은 통상 결과의 플랫폼 외 저장을 30일로 제한한다. 두 회사 모두 자체 상품·계약 대상으로 지역별 POI 데이터 납품과 앱 배포권을 문의할 후보. TomTom은 Map Data 맞춤 계약 창구를 공개한다. 검색 API 일반 구독으로 영구 배포할 권리는 확인하지 못했다. | 높음. 국가·필드·갱신 주기·배포 기기 수에 따른 견적, 공개 정액 미확인. 원본 DB 구매 시 갱신분 적재·중복 제거까지 부담. [HERE 약관](https://legal.here.com/us-en/terms/here-platform-terms), [HERE 문의](https://www.here.com/contact), [TomTom 가격·영업](https://docs.tomtom.com/pricing) |

상용 견적에는 **사용자가 선택한 POI 몇 건만 보존하는 안**과 **국가별 전체 DB를 납품받는 안**을 분리해 요청한다. 동일한 예상 월 활성 사용자·월 신규 장소 수로 최소보장금, 초과 단가, 갱신·폐점 통지, 국내외 지도 표시, 유료 앱, 단말 SQLite, 기기 이전 백업, 동행인 공유, 계약 종료 후 기존 여행 열람을 각각 기재하게 한다. 특히 종료 후 열람권이 빠지면 몇 달 전 만든 일정을 계속 열 수 있다는 제품 약속을 지키기 어렵다.

## 경쟁 서비스에서 공개적으로 확인되는 범위

| 서비스 | 확인된 기능과 시사점 |
|---|---|
| Wanderlog / TripIt | Wanderlog는 여행 계획 오프라인 접근을 안내한다. TripIt은 로그인 상태를 유지하면 연결 없이 여행 정보를 볼 수 있다고 명시한다. 출국 전에 일정이 기기에 준비됐는지 표시하는 UX의 참고 사례다. [Wanderlog 공식 안내](https://wanderlog.com/blog/2024/10/15/how-to-ensure-your-travel-plans-are-accessible-offline/), [TripIt 도움말](https://tripit.freshdesk.com/en/support/solutions/articles/103000063436-using-mobile-apps-without-connectivity) |
| 트리플 / 마이리얼트립 | 트리플은 NOL로 일정 이관을 제공하고 별도 저장 기능 등 이관 범위의 한계를 안내한다. 마이리얼트립 공식 안내로 확인되는 것은 예약 상품 이용일 관리다. 일반 POI의 오프라인 보존 방식은 확인하지 못했다. [트리플 이관 안내](https://triple.guide/articles/1b62be09-5cc2-4ff2-a73f-afee9b3d2c9a), [마이리얼트립 예약 안내](https://help.myrealtrip.com/hc/ko/articles/360051465472) |
| Stippl / Google Travel 관련 서비스 | Stippl은 지도·예약 링크를 받아 여행 장소로 추가하고 공개 일정을 복사하는 기능을 소개한다. Google은 Gmail 예약 정보의 조회와 Google Maps 장소 목록 저장을 안내한다. Google Travel 자체의 저장 스키마는 미확인이다. [Stippl](https://www.stippl.io/), [Google 예약 조회](https://support.google.com/websearch/answer/1710607), [Google Maps 장소 목록](https://support.google.com/maps/answer/3184808) |

위 서비스들의 저장 필드, 캐시 만료 방식, 공급사 특약 단가는 공개 자료에서 확인하지 못했다. 경쟁 제품의 오프라인 화면은 사용자 수요를 보여 주지만 제3자 앱의 저장권을 입증하지 않는다.

## 백업과 기존 데이터 이전

1. **저장 모델.** 방문 순서·일시·메모·별칭은 일정 본체로, 공급자와 ID·링크는 참조로 둔다. 좌표·표시명·주소마다 원천과 이용조건을 기록한다. ‘카카오 ID + 관광공사 좌표’처럼 한 행에서도 출처가 다르다. Google 임시 좌표는 만료시각이 있는 별도 캐시에만 두고 파일·OS 자동 백업에서 제외한다.
2. **내보내기.** 개인 이전용 JSON에는 일정 구조, 직접 쓴 값, 독립 좌표, Google ID, 카카오맵 연결용 ID·URL, 반출이 허용된 공개 데이터와 출처·라이선스 고지만 포함한다. ID 보관 허용을 공개 POI 목록 배포권으로 확대하지 않는다. 공유 텍스트에는 독립 별칭·시간·메모를 기본으로 쓴다. 공급사 이름·주소·임시 좌표, 검색 응답, 지도 타일은 제외한다. 상용 데이터는 계약에 기기 이전권과 동행인 공유권이 각각 있을 때만 해당 경로를 연다.
3. **기존 설치.** DB v2 → v3 마이그레이션과 백업 v1 → v2 변환을 제안한다. 현재 장소 행에 공급자 ID·취득시각이 없고 과거 네이버 상호 흔적도 있다. 국가·이름으로 출처를 추정하거나 오늘부터 30일로 간주하지 않는다. 트랜잭션에서 여행·일차·장소의 연결과 순서·직접 쓴 메모·시간을 유지하고, 출처 불명 장소명·주소·좌표는 재사용을 중단하고 삭제한다. 도시 목적지처럼 Nominatim 유래가 별도로 입증되는 데이터는 ODbL 표시와 함께 처리한다. 변환 실패 시 롤백하고 원본 값을 화면이나 공유로 노출하기 전에 재시도한다.
4. **사용자 복구.** ‘2일차에 위치를 다시 연결할 장소 3개’로 안내한다. 빈칸에서 별칭·예약 주소를 입력하거나 새로 검색한다. 과거 응답을 보여 주며 확인받는 절차는 피한다. 구 백업도 삽입 전에 같은 변환을 하고, 미지원 버전은 거절한다. 앱 소유 임시 백업을 정리하고 외부로 이미 보낸 파일은 앱이 회수할 수 없으므로 새 백업으로 대체하도록 알린다. 출시 검증에는 구 DB·구 JSON 복원, 재실행, 비행기 모드, 31일 경과, 공유 텍스트·JSON의 제한 필드 누출을 포함한다. [기존 저장분에 대한 담당자 답변](https://devtalk.kakao.com/t/api-1-id/152865)

## 수익 단계별 결정

- **무료 개인 앱.** 먼저 제한 필드의 저장·공유를 중단하고, 기존 일정 구조를 보존하는 이전과 별칭·메모·ID를 출시한다. 국내 TourAPI 검색과 직접 입력을 제공한다. 해외 Google 상세는 사용자가 열 때 호출하고 첫 버전은 디스크 캐시 없이 운영한다. 오프라인에서 보장할 기능을 일차별 목록·시간·메모·독립 좌표로 명시한다. 지도 배경 자체의 오프라인 제공은 별도 범위다.
- **사용자 증가.** 장소 선택 후 재입력 이탈률, 도시별 미검색률, 오프라인 핀 보유율, 여행 한 건당 검색·상세 호출비를 측정한다. 누락이 많은 주요 도시부터 Overture 또는 FSQ의 지역 추출본으로 검색을 시험한다. 동일한 표본에서 상호·위치 오차·폐점률을 비교해 공공 데이터로 충분한 지역은 그대로 둔다. 지역 DB는 서버 검색 후 선택한 곳만 단말에 보존하는 방식으로 시작할 수 있다.
- **유료화.** 독립 라이선스 데이터의 오프라인 여행팩과 일정 편집·협업의 수익성을 먼저 계산한다. 월 구독 순수입에서 스토어 수수료·검색료·색인 및 갱신비를 뺀 금액이 공급사 최소보장금을 감당할 때 지역별 POI 계약을 선택한다. 카카오·Google에는 기존 검색 경험을 유지할 소량 선택 저장 특약을 병행 문의한다. 계약 성사가 불확실하므로 유료 기능 출시를 그 답변에 의존시키지 않는다.
