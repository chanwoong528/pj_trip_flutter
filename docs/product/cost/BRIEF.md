# 검색 비용 토론 (Fable × Codex, 깊게)

## 질문
카카오 로컬 API와 구글 Places API (New) 호출 비용을 **줄이거나**, 정책을 지키면서 **다른 방식으로 캐싱**할 방법이 있나 없나? (사진 기능은 범위 밖)

## 반드시 읽을 것
- 코드: `lib/services/service_search.dart`, `lib/services/place_resolver/*.dart`, `lib/db/google_coord_cache.dart`, `lib/store/pods_place_view.dart`, `lib/screens/screen_search.dart`, `lib/screens/screen_map.dart`(지도 길게 누르기), `lib/db/model/model_place.dart`
- 제품 맥락: `docs/product/README.md`, `docs/product/FACTS.md`
- 현재 정책 해석(이미 구현됨):
  - 공급자 데이터(상호·주소·분류)는 저장하지 않는다. 장소 ID와 사용자 입력만 저장한다.
  - 구글 좌표는 최대 29일 캐시한다.
  - 표시할 때 다시 조회한다. 카카오는 ID 조회 API가 없어서, 사용자 검색어로 재검색해 ID 일치를 찾는다.
- 현재 비용 구조(FACTS.md):
  - 구글 Text Search Pro는 1,000건당 $32, 월 5,000건 무료(재확인 필요).
  - 카카오 무료 쿼터는 계정의 첫 앱에만 적용된다.
  - 사용자는 구글 콘솔에서 일일 할당량 상한을 걸기로 했다.

## 따질 것 (각 항목에 "가능/불가/조건부"와 근거·예상 절감률(추정 표시)·구현 비용을 붙인다)
1. 호출 수 줄이기: 디바운스·제출 시에만 검색, 세션 토큰(Autocomplete 세션 가격), 필드 마스크 축소(Pro→Essentials/IDs only SKU), 페이지 크기, 중복 요청 합치기, 지도 화면의 재조회 빈도
2. 더 싼 SKU·API로 바꾸기:
   - 구글: Text Search Essentials(IDs only), Place Details Essentials, Autocomplete + 세션, Nearby Search 대체
   - 카카오: 키워드 검색 대신 다른 엔드포인트
3. 정책이 허용하는 캐싱:
   - 구글: place_id 무기한 저장, 좌표 30일, 그 밖의 콘텐츠 금지
   - 카카오: 로컬 API 결과 저장 제한
   - 각 약관 원문 근거를 링크로 단다.
   - 세션 메모리 캐시, 기기 간 공유 불가 문제
4. 구조를 바꾸는 방법:
   - 재조회 자체를 없애기(사용자가 직접 핀을 확정해 좌표를 "사용자 입력"으로 만들기 — 정책상 가능한가?)
   - 지도 SDK의 무료 기능(지도 위 POI 탭으로 장소 정보 받기 등)
   - 공급자가 제공하는 공유 URL·딥링크로 대체
   - OpenStreetMap/Nominatim·Overpass·Photon 같은 무료 대안(품질·약관·국내 정확도)
5. 서버 프록시 캐시: 서버를 두면 무엇이 달라지나? 비용과 정책 측면에서. 지금은 서버 없음이 원칙이다.
6. 우리 앱의 실제 호출 패턴을 코드에서 세어라:
   - 여행 1건(국내/해외)에서 검색·재조회가 몇 번 나는지
   - 어디가 가장 큰 비용원인지

## 규칙
- 약관·가격은 공식 문서 링크를 근거로 단다. 확인 못 하면 "미확인"이라고 쓴다.
- 추정 숫자에는 "추정"이라고 표시한다.
- 듣기 좋은 결론 대신 "안 되는 건 안 된다"고 쓴다.
- 코드는 수정하지 않는다. 지정된 md 파일만 쓴다.
