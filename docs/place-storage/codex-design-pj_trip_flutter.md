# pj_trip_flutter 장소 저장 최종 설계

2026-12-10 · 국내 장소 검색은 카카오 Local, 해외 장소 검색은 Google Places (New), 여행 생성의 도시 검색은 기존 Nominatim을 유지한다. 이 문서는 구현 제안이다.

**사용자가 장소를 고르면 방문 계획과 공급자의 장소 ID를 저장한다.** 검색 당시의 이름·주소·좌표는 화면에서만 쓴다. 여행을 다시 열면 목록은 SQLite에서 즉시 그린다. 지도나 상세에 필요한 공급자 값은 그 시점에만 조회한다. 몇 달 후 비행기 모드에서도 일정 순서·별칭·시간·메모·독립적으로 확보한 핀은 남는다. 공급자 검색만으로 저장한 장소는 재시작 후 오프라인 핀이 없을 수 있다. 저장 시트에서 이 차이를 미리 알려 준다.

## 1. SQLite v3와 데이터 경계

현재 DB 파일명은 이미 pj_trip_v3.db이고 실제 schemaVersion은 2다. 파일명을 유지하고 스키마 버전만 3으로 올린다. travel은 여행 단위, trip은 일차, place는 방문 한 건이다. 같은 카페를 여러 날 방문할 수 있으므로 공급자 ID에는 UNIQUE를 걸지 않는다. 다음은 새 place 테이블의 정의다.

~~~sql
CREATE TABLE place_v3 (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tripId INTEGER NOT NULL REFERENCES trip(id),
  placeOrder INTEGER NOT NULL,
  memo TEXT NOT NULL DEFAULT '',
  visitTime TEXT,
  userLabel TEXT,
  userAddress TEXT,
  provider TEXT CHECK (provider IN ('kakao','google')),
  providerPlaceId TEXT,
  kakaoUrl TEXT,
  userQuery TEXT,
  pinLat REAL, pinLng REAL,
  pinSource TEXT CHECK (pinSource IN ('manual_coordinate','device_gps','kakao_free_pin')),
  CHECK ((provider IS NULL AND providerPlaceId IS NULL)
      OR (provider IS NOT NULL AND providerPlaceId IS NOT NULL AND length(providerPlaceId)>0)),
  CHECK ((kakaoUrl IS NULL AND userQuery IS NULL) OR provider IS 'kakao'),
  CHECK ((pinSource IS NULL AND pinLat IS NULL AND pinLng IS NULL)
      OR (pinSource IS NOT NULL AND pinLat IS NOT NULL AND pinLng IS NOT NULL
          AND pinLat BETWEEN -90 AND 90 AND pinLng BETWEEN -180 AND 180)),
  CHECK (pinSource IS NOT 'kakao_free_pin' OR provider IS NULL)
);
~~~

- userLabel·userAddress는 빈 입력란에서 독립적으로 입력받는다. 자동 완성된 API 값이나 확인·수정한 API 값은 쓰지 않는다. userQuery는 해당 후보 목록을 생성한 실제 제출 검색어다. 제목·주소를 대신 넣지 않는다. provider가 없는 행은 수동 일정이나 다시 연결할 일정이다. 독립 좌표가 공급자 핀과 달라도 사용자 핀을 덮어쓰지 않는다. [카카오 담당자 답변](https://devtalk.kakao.com/t/api-1/152308)
- 국내 place ID·place_url은 카카오맵 연결용이다. URL은 HTTPS 및 허용한 카카오 장소 호스트·경로를 검사한다. Google은 id만 보관한다. 공급자 표시명·주소·검색 응답 원문·역지오코딩 주소·SDK 라벨명·공급자 좌표용 컬럼은 만들지 않는다. Google 좌표 30일 디스크 캐시도 이번 버전에서 사용하지 않는다. [카카오 답변](https://devtalk.kakao.com/t/api-1-id/152865), [Google 정책](https://developers.google.com/maps/documentation/places/web-service/policies), [서비스별 약관 §15](https://cloud.google.com/maps-platform/terms/maps-service-terms)
- 독립 핀은 수기 위경도, 동의를 받아 직접 얻은 기기 GPS, 국내 검색과 분리된 자유 핀만 허용한다. 첫 버전에 원천 라이선스가 다른 공공 좌표 필드는 두지 않는다. 이후 보조 기능으로 도입할 때 sourceDataset·recordId·release·license와 반출 가능 여부를 함께 모델링한다. [국내 자유 핀에 대한 담당자 답변](https://devtalk.kakao.com/t/api/151647)

## 2. 실제 코드의 변경 지점

| 경로와 변경 | 책임과 호출 경계 |
|---|---|
| 수정 lib/domain/place_candidate.dart, lib/services/service_search.dart | 검색 후보는 화면용 title/address/lat/lng와 provider/id/url/submittedQuery를 가진다. fromKakao는 id·place_url, fromGoogle은 id를 읽는다. 기존 Google 검색 마스크에 places.id를 추가한다. 검색 응답과 제출 검색어를 함께 반환해 입력창을 바꾼 후에도 올바른 쿼리가 남도록 한다. fromKakaoAddress와 fromNominatim은 POI 참조로 변환하지 않는다. Details GET은 field mask 형식이 검색 POST와 달라 별도 메서드로 구현한다. |
| 신설 lib/domain/place_reference.dart | 저장 입력 SavePlaceInput과 독립 핀 IndependentPin을 정의한다. API 후보를 통째로 넣는 생성자 없이, 참조 ID·사용자 입력·검증된 핀만 받는다. |
| 수정 lib/db/app_database.dart, lib/db/model/model_place.dart, lib/db/travel_repository.dart, lib/store/current_travel/pods_current_travel.dart | addPlace(tripId, SavePlaceInput), relinkPlace(localId, reference), updateIndependentPin을 제공한다. Repository는 HTTP를 호출하지 않는다. 조회가 실패해도 정렬·다른 날 이동·메모 수정과 SQLite 트랜잭션이 독립적으로 동작한다. relink는 기존 방문 id와 메모·순서를 보존한다. |
| 신설 lib/services/place_resolver.dart, lib/store/pods_place_resolver.dart | resolve(reference, need, locale)는 로딩·성공·오프라인·미발견·쿼터초과·일시실패를 구분한다. 화면/여행 범위 Riverpod provider가 resolver와 진행 중 요청 및 화면 메모리를 소유한다. visibleMap과 openDetail의 필요 필드를 구분한다. 화면 이탈·백그라운드에서 제거하고 늦게 끝난 응답은 세대 번호로 버린다. 앱 DB·파일·로그에 응답을 남기지 않는다. |
| 수정 lib/screens/screen_search.dart, lib/screens/screen_map.dart, lib/components/ui/bot_sheet_save_place.dart, lib/components/ui/bot_sheet_place_detail.dart, lib/components/ui/list/list_places.dart | 저장 시트가 현재의 addPlace(candidate) 직접 호출을 대체한다. 목록은 저장 모델, 상세는 저장 모델과 화면 한정 응답을 조합한다. 누락 좌표를 0,0으로 채우지 않는다. |
| 수정 lib/domain/map_view_model.dart, lib/components/map/trip_map.dart, lib/components/map/map_google.dart, lib/components/map/map_kakao.dart | ModelPlace 목록 대신 원래 순번이 든 마커와 연속된 점 구간을 받는다. placesDrawKey에 id·순번·표시 좌표·표시명·구간을 반영한다. 비동기 마커 생성이 이전 일차 결과로 덮어쓰지 않게 한다. |
| 수정 lib/services/service_navigation.dart, lib/services/service_share.dart, lib/services/service_backup.dart, lib/db/model/model_trip.dart, lib/db/model/model_travel.dart | 길찾기는 provider ID 또는 독립 핀으로 생성한다. 공유·백업은 저장 전용 직렬화만 사용한다. 도시 목적지의 Nominatim 출처를 내보내기·복원 시 보존한다. lib/screens/screen_home.dart에는 이전 완료·구 백업 복원 결과를, lib/screens/screen_travel.dart에는 도시 검색 결과 출처를 표시한다. |

## 3. 화면과 네트워크 동작

| 화면 | 사용자가 보는 동작 |
|---|---|
| 검색 → 저장 | 기존 국내 키워드·해외 Text/Nearby 검색을 사용한다. 선택한 공급자 이름은 읽기 전용 미리보기다. 별칭·메모·시간은 독립 입력이고 별칭 없이도 저장된다. 시트에는 ‘이 장소의 상세와 지도 위치는 온라인에서 확인할 수 있어요’를 표시한다. 오프라인이면 검색 실패를 빈 결과와 구별하고 수동 일정 추가를 제공한다. |
| 지도 길게 누르기 | 기존 국내 reverseGeocodeKakao는 주소 미리보기만 허용하며 POI ID를 만들지 않는다. 별도의 ‘직접 핀 추가’는 검색 결과·검색 카메라·미리 선택된 마커가 없는 새 화면에서 여행 도시 중심으로 시작한다. 사용자가 직접 누른 지점과 빈칸에 쓴 이름만 저장한다. 해외 길게 누르기는 기존 Nearby 선택을 유지하며 선택한 POI의 ID만 저장한다. 해외 Google 지도 탭을 독립 핀으로 분류할 승인은 확인 전까지 보류한다. |
| 일차별 목록 | SQLite 즉시 표시. 별칭이 없으면 ‘2일차 · 장소 3’처럼 현재 순서를 표시한다. 전체 목록의 이름을 채우기 위해 열 때마다 N건을 호출하지 않는다. 미해결 행도 순서 변경·이동·메모 수정 가능하다. |
| 지도 | 사용자가 현재 일차 지도를 열면 독립 핀부터 그린다. 화면에 실제로 필요한 방문지만 제한된 동시 요청(초깃값 2개)으로 조회한다. 연결 실패 시 먼저 그린 핀을 유지한다. 예컨대 1·2·4·5번 좌표만 있으면 마커 번호는 그대로, 선은 1–2와 4–5만 그린다. 이 선은 방문 순서선이다. 오프라인에서는 남은 독립 좌표 수와 ‘지도 위치 3/5곳 준비됨’을 표시한다. 지도 타일이 없으면 목록과 방문 순서를 볼 수 있게 한다. 배경지도 다운로드는 제공 범위에 넣지 않는다. |
| 상세·길찾기 | 별칭·메모·시간을 먼저, 온라인 응답을 아래 별도 영역에 출처와 함께 표시한다. 국내는 카카오 링크가 남아 있으면 좌표 없이도 길찾기가 가능하다. 해외는 Google Maps URL을 사용한다. 좌표도 ID도 없는 행은 위치 재연결을 제공한다. 네트워크가 필요한 외부 앱 동작을 오프라인 보장 항목으로 계산하지 않는다. |
| 공유·백업 | 메시지 공유는 별칭·시간·메모와 선택한 공급자 공식 링크를 사용한다. API 상호·주소나 임시 좌표로 링크를 만들지 않는다. 개인 이전 백업은 아래 v2 명세를 따른다. |

카카오 길찾기는 /link/to/{장소ID}다. Google 장소 표시는 /maps/search/?api=1에 query와 query_place_id, 길찾기는 /maps/dir/?api=1에 destination과 destination_place_id를 함께 전달한다. 필수 텍스트 매개변수는 독립적으로 입력한 식별 가능한 검색어·주소를 우선한다. 신뢰할 텍스트가 없으면 현재 온라인 상세의 목적지를 외부 Google Maps로 즉시 여는 동작으로 한정하고, 오래된 ID로 엉뚱한 목적지에 안내하지 않도록 확인한다. [카카오 URL 가이드](https://apis.map.kakao.com/web/guide/), [Google Maps URLs](https://developers.google.com/maps/documentation/urls/guide)

## 4. 국내 resolver와 호출 예산

1. 같은 화면에 검색 결과가 살아 있으면 선택 직후 그 결과를 다시 쓴다. 재시작 후에는 직접 제출했던 userQuery로 keyword.json을 호출한다. 요청 키는 실제 쿼리·페이지·검색 옵션, 결과 키는 provider와 ID다. 동시에 같은 쿼리가 필요하면 요청 한 건으로 합친다.
2. 응답에서 id가 저장 ID와 정확히 일치할 때만 이름·주소·마커를 표시한다. 첫 페이지에 없으면 상세에서 사용자가 ‘더 찾아보기’를 누를 때만 다음 페이지를 조회하고 종료 페이지에서 멈춘다. userQuery 없음·미발견·폐업 의심 시 제목 유사도로 다른 지점을 골라 넣지 않는다. 별칭·place_url을 유지하고 재연결은 사용자가 새로 선택할 때 수행한다.
3. 401/403은 키·권한 오류로 자동 재시도하지 않는다. 429는 제공자 상한을 표시하고 연속 호출을 멈춘다. 타임아웃·5xx는 현재 화면에서만 재시도할 수 있다. 실패가 저장 데이터 삭제를 유발하지 않도록 한다. 프록시를 나중에 넣어도 응답·검색어·좌표 로그, 여러 사용자 간 공용 응답 캐시는 만들지 않는다.
4. 첫 활성 앱 무료 대상 기준 키워드 검색 일 100,000건, 유료 추가 쿼터 2원/건이다. 예컨대 서로 다른 검색어로 등록한 20곳을 새 화면에서 모두 조회하면 최대 20건(첫 페이지), 같은 화면에서 그중 5곳의 상세를 열어도 이미 받은 값이면 추가 0건이다. 쿼터를 소진한 뒤 유료 호출 1만 건이면 2만원이다. 실제 무료 적용은 개발자 계정과 콘솔 설정을 확인한다. [재검색 담당자 답변](https://devtalk.kakao.com/t/api-1-id/152865), [공식 쿼터](https://developers.kakao.com/docs/ko/getting-started/quota)

## 5. 해외 resolver와 캐시 결정

- 사용자 동작에 따라 GET /v1/places/{id}를 호출한다. 지도는 location, 주소만 필요하면 formattedAddress, 상호가 필요한 상세는 displayName,formattedAddress,location을 요청한다. 언어와 실제 요청 필드를 요청 키에 포함한다. 이미 화면에 있는 상위 필드 응답은 하위 요청을 충족한다. ID가 폐기된 경우 재연결 UI를 제공한다. ID 갱신만 필요할 때의 IDs Only 호출로 상호·위치를 얻을 수는 없다.
- **v3 결정은 디스크 캐시 미도입이다.** §15.3은 연속 30일 뒤 좌표 삭제를 요구한다. 앱이 90일간 실행되지 않은 사례에서 다음 실행 시 삭제하면 충분하다는 명시 답변을 확인하지 못했다. 별도 파일을 OS 백업에서 제외해도 삭제 기한 문제는 남는다. 살아 있는 화면의 메모리만 사용하고 백그라운드·종료·화면 이탈 시 폐기한다. 장시간 열린 화면도 취득 후 최대 30일 전에 폐기하도록 짧은 화면 캐시 수명(예: 5분)을 둔다. 주기적 일괄 갱신·여행 전체 프리페치는 수행하지 않는다.
- 공개 글로벌 요금의 첫 구간에서 Details Essentials는 월 1만 무료 후 $5/1천, displayName 포함 Pro는 월 5천 무료 후 $17/1천이다. Text/Nearby 검색 Pro는 각각 월 5천 무료 후 $32/1천이다. 예컨대 지도 위치만 월 2만 요청이면 Details 약 $50이고 동일 건수의 상호 상세는 약 $255다. 검색 비용은 별도다. 개발·운영 환경의 실제 청구 계정, SKU별 무료량, 예산 알림과 호출 상한을 구분해 관리한다. [서비스별 약관](https://cloud.google.com/maps-platform/terms/maps-service-terms), [Details 필드](https://developers.google.com/maps/documentation/places/web-service/place-details), [공식 가격](https://developers.google.com/maps/billing-and-pricing/pricing)

## 6. 마이그레이션과 백업 JSON v2

**같은 DB를 한 트랜잭션으로 올린다.** 기존 V1/V2 생성 코드는 유지한다. _onUpgrade에 oldVersion < 3 분기를 추가한다. 새 place_v3에 id·tripId·placeOrder·메모·방문시각을 복사하고 필수 관계·행 수·일차별 순서를 검증한 다음 기존 place를 교체한다. 과거 nullable 순번은 tripId별 기존 조회 순서와 id를 이용해 안정적으로 복원한다. 부모 없는 행 등 관계 손상은 조용히 삭제하지 말고 롤백 후 개수를 진단한다. SQLite 업그레이드 콜백 내부에서 중첩 트랜잭션을 열지 않는다. SQL에 placeName·placeAddress·lat·lng·navigationUrl 값을 새 필드로 옮기는 경로가 없어야 한다. 마이그레이션에서 네트워크를 호출하지 않는다.

도시 단위 travel.placeName/lat/lng/bounds와 개별 방문지 place를 구분한다. 현재 도시 생성 경로에서 Nominatim 출처가 입증되는 도시 정보에는 OpenStreetMap 기여자·ODbL 표시를 붙인다. 옛 도시 출처가 입증되지 않으면 공급자를 추정하지 않고 도시 재선택 상태로 둔다. 이를 지원하려면 model_travel의 필수 좌표와 isInKorea 분기를 nullable 목적지 상태로 조정하고, 재선택 전에는 지역별 검색·지도만 잠근다. 여행 제목·일차·일정 열람은 유지한다. 숫자 0으로 국내외를 결정하지 않는다.

백업의 최상위 format은 기존 pj_trip_backup, version은 2, travels→trips→places 배열 순서는 기존 규칙을 유지한다. 아래는 v2 places 배열의 원소 예시다.

~~~json
{
  "userLabel": "둘째 날 점심",
  "userAddress": null,
  "memo": "12시 예약",
  "visitTime": "12:00",
  "reference": {"provider":"kakao","id":"18577297","url":"https://place.map.kakao.com/18577297","userQuery":"카카오판교아지트"},
  "independentPin": null
}
~~~

독립 핀이 있으면 independentPin 객체에 source·lat·lng만 쓴다. 단말 로컬 ID 대신 배열 순서로 복원하고 참조가 없는 방문도 허용한다. 여행 도시의 출처·필요 고지는 여행 수준에서 함께 내보낸다. Google의 임시 값, 카카오 응답 이름·주소·좌표, 출처 없는 pin과 범용 URL은 제외한다. 내보내기와 텍스트 공유를 같은 허용 필드 정책으로 검사한다.

복원은 기존의 ‘추가 가져오기’를 유지한다. v1은 메모·시간·배열 순서만 방문지에 반영하고 위치를 다시 연결하도록 표시한다. v2는 공급자 enum, ID, 링크 호스트, 위경도 쌍·범위·유한성, pinSource, HH:mm을 검증한다. 1·2 외 버전이나 잘못된 필드는 단일 가져오기 트랜잭션 전체를 롤백한다. 과거 공유용 임시 JSON은 앱 소유 경로에서 정리하고 외부 전달본은 새 백업으로 대체하라고 안내한다. OS가 이전 DB 백업을 복원해도 사용 전에 v3 변환을 거쳐야 한다. 출시 검증은 새 설치·V1/V2 업그레이드·v1/v2 JSON·비행기 모드 재시작·중복 쿼리·ID 불일치·429·일차 전환 중 늦은 응답·지도 중간 핀 누락·공유 파일 누출을 포함한다.

## 7. 사업 단계와 서면 문의 초안

무료 출시 때는 검색과 기본 일정 저장을 유지하고 오프라인 위치가 없는 장소 수를 표시한다. 성장기에는 여행당 검색·상세 비용, 재검색 ID 적중률, 직접 핀 입력 이탈률, 독립 핀 보유율을 측정한다. 사용량이 커지면 프록시에 키 제한·사용량 집계·쿼터 차단을 두되 일정 DB는 단말에 남긴다. 소진공·TourAPI는 기존 검색을 대체하지 않는 보조 위치 취득만 검토한다. 151647의 일회성 공공 POI 조회 사례는 카카오 ID까지 폐기한 구조다. 이 앱처럼 ID를 보존하면서 공공 레코드와 연결하는 구조는 별도 확인 후 도입한다. 유료화는 일정 협업 등 자체 기능부터 검토하고 API 활용 기능 과금·영구 저장·계약 종료 후 보존 권리를 각각 견적 받는다. [카카오 사례 답변](https://devtalk.kakao.com/t/api/151647), [카카오 유료화 관련 답변](https://devtalk.kakao.com/t/local-api/151190)

**카카오 DevTalk·제휴 문의 초안**

> 국내 여행자가 일차별 일정을 만드는 Flutter 앱입니다. 키워드 검색은 카카오만 사용합니다. SQLite에는 ID·place_url·사용자가 제출한 원래 검색어·독립 별칭만 남기고, 화면을 다시 열면 검색어로 조회해 ID가 일치할 때만 표시합니다. ① 이 참조를 사용자의 기기 이전용 JSON에 담고, 동행인에게는 카카오 공식 링크를 공유해도 되는지 각각 확인 부탁드립니다. ② 검색과 분리된 카카오 지도에서 역지오코딩·POI 스냅 없이 직접 찍은 좌표와 이름을 저장하고 기기 간 복원하는 방식에도 151647 답변이 적용됩니까? ③ 같은 답변의 공공 POI 일회성 조회에서 카카오 상호·좌표는 즉시 폐기하고 공공 레코드와 카카오 ID·URL만 함께 보존해도 됩니까? ④ 지도·검색은 무료로 유지하고 동행인 협업·일정 편집에 구독료를 받는 경우와 오프라인 장소 기능에 과금하는 경우를 각각 안내해 주십시오. ⑤ 선택한 장소에 한해 이름·주소·좌표 보존, 기기 이전·동행인 공유, 계약 종료 후 기존 일정 열람을 허용하는 특약과 최소 요금이 있습니까?

**Google Maps Platform 영업·지원 문의 초안**

> 한국 청구 계정으로 Places API (New)를 사용하는 여행 일정 앱입니다. 사용자가 선택한 장소 ID만 SQLite에 보존하고 사용자 동작 시 Details를 요청합니다. ① 개인 기기 이전용 JSON의 ID와 동행인에게 보내는 Maps URL의 허용 범위를 확인 부탁드립니다. ② 향후 좌표를 별도 기기 캐시에 넣고 백업에서 제외할 경우, 30일 넘게 미실행된 기기에서 다음 실행 전까지 물리 삭제할 수 없습니다. 만료 직후 사용 금지와 다음 실행 시 선삭제가 §15.3을 충족합니까? ③ Places·역지오코딩 호출이나 POI 스냅 없이 빈 Google 지도에서 사용자가 임의로 찍은 좌표를 직접 쓴 별칭과 함께 장기 저장·백업할 수 있습니까? ④ 선택한 POI의 이름·주소·좌표를 단말에서 오프라인 열람하고 기기 이전·동행인 공유·계약 종료 후 기존 일정 조회까지 허용하는 계약이 있다면 대상 국가·최소보장금·초과 단가를 안내해 주십시오.

문의 초안은 발송하지 않았다. 공급자의 개별 승낙, 유료 특약 가격, 실제 오프라인 지도 타일 가용성은 확인되지 않았다.
