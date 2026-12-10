# 구현 지시: 장소 저장 약관 대응 (스키마 v3)

## 읽을 것 (이 순서로)
1. `docs/place-storage/README.md`: 최종 결정. 설계 문서와 충돌하면 이 파일이 우선한다.
2. `docs/place-storage/claude-design.md`: 기본 설계(파일 구조, 스키마, 화면 동작, resolver 알고리즘).
3. `docs/place-storage/codex-design-pj_trip_flutter.md`: 보완 설계. 아래 "결정"에 적힌 항목만 이 문서를 따른다.

## 결정 (README와 같다. 다시 적어 둔다)
- 검색 UX는 바꾸지 않는다. 국내는 카카오 키워드 검색, 해외는 구글 Text 검색과 Nearby 검색을 그대로 쓴다.
- `place` 테이블에 API 상호·주소·좌표를 저장하지 않는다. 저장하는 필드는 provider, providerPlaceId, userQuery, userLabel, pinLat, pinLng, pinSource, memo, visitTime, placeOrder, tripId다.
- **구글 좌표 캐시는 넣는다.** 앱 캐시 디렉터리에 별도 SQLite 파일(`place_coord_cache.db`)을 두고, 29일 동안 보관하며, 앱을 시작할 때 만료분을 지운다. 백업 JSON에는 넣지 않는다.
- **국내 핀은 Codex 안을 따른다.** 검색 결과 지도에서 길게 눌러 찍은 좌표는 저장하지 않는다.
  - 국내에서 길게 누르기는 지금처럼 주소 미리보기만 하고 저장하지 않는다. 시트에 "직접 핀 찍기로 저장하세요" 안내를 띄운다.
  - 대신 "직접 핀 찍기" 화면을 새로 만든다. 검색 결과 마커가 없고, 카메라는 여행지 중심에서 시작한다. 역지오코딩과 POI 스냅을 하지 않는다. 사용자가 탭한 좌표와 빈칸에 직접 쓴 이름만 저장한다(`pinSource='manual_pin'`). 진입점은 지도 화면의 버튼이다.
  - 해외 길게 누르기는 지금처럼 Nearby 후보를 보여 주고, 고르면 place_id만 저장한다. 해외 자유 핀도 국내와 같은 "직접 핀 찍기" 화면으로 만든다.
- 카카오 응답 좌표를 길찾기 링크나 외부 지도에 넘기지 않는다.
  - 카카오 장소: `https://place.map.kakao.com/{id}`로 열고, 길찾기는 `https://map.kakao.com/link/to/{id}`를 쓴다.
  - 핀: 사용자 좌표로 링크를 만든다.
  - 구글: Maps URL에 `query_place_id`나 `destination_place_id`를 넣는다.
- 저장 시트의 "내가 부를 이름"은 빈칸으로 둔다. API 상호는 placeholder로만 보여 주고, 기본값으로 채우지 않는다.
- 마이그레이션: 기존 place 행은 `provider='unlinked'`로 바꾼다. placeName, placeAddress, lat, lng, navigationUrl은 버리고 memo, visitTime, placeOrder는 유지한다. travel 테이블은 그대로 둔다. 업그레이드가 끝나면 open 직후 VACUUM을 한 번 실행한다.
- 백업 JSON은 v2로 바꾼다. 가져오기는 v1과 v2를 모두 받는다. v1은 unlinked로 변환한다.
- 공유 텍스트에는 라벨(없으면 "장소 N"), 시각, 메모, 공식 링크만 넣는다. API 상호와 주소는 넣지 않는다.
- 출처 표기 화면을 추가한다. OpenStreetMap(© OpenStreetMap contributors, ODbL), Google, "장소 검색: 카카오맵 오픈 API"를 넣고, 홈 메뉴에서 들어가게 한다.
- 오프라인이나 해석 실패 상태를 UI에 보여 준다: 상태 칩, "위치를 다시 연결해 주세요", 경로선은 좌표가 연속된 구간만 잇는다. 마커 번호는 원래 순서를 따른다.

## 범위
- `lib/**`, `test/**`, `pubspec.yaml`(필요할 때만), `lib/l10n/*.arb`와 생성 파일(`flutter gen-l10n`), riverpod 생성 파일(`dart run build_runner build --delete-conflicting-outputs`).
- `ios/`, `android/`, `.env`, README 이외의 문서는 건드리지 않는다. README의 출시 체크리스트 61번째 줄 항목은 완료로 바꿔도 된다.
- 이 저장소에는 사용자가 아직 커밋하지 않은 작업이 많다. git checkout, stash, reset, commit은 하지 않는다.

## 코드 규칙
- 기존 코드 스타일을 따른다. Riverpod 코드 생성, hooks, 기존 상수 위치, l10n 키 명명.
- early return, 의미 있는 이름, 매직 넘버는 상수로 둔다.
- Repository는 HTTP를 호출하지 않는다. resolver는 디스크에 응답을 쓰지 않는다(구글 좌표 캐시만 예외).

## 완료 조건
1. `flutter analyze`에서 오류와 경고가 0건이다. info는 기존 수준을 넘지 않는다.
2. `flutter test`를 전부 통과한다. 다음 테스트를 새로 넣는다.
   - v2 DB를 v3로 마이그레이션: 행 수, 순서, 메모가 유지되고 금지 컬럼이 없어야 한다.
   - 백업 v1과 v2 가져오기.
   - 백업과 공유 텍스트에 금지 필드(상호, 주소, 응답 좌표)가 새지 않는지 확인.
   - 카카오 resolver: ID 일치, 페이지 넘김, 미발견, 429, 오프라인. 가짜 http 클라이언트를 쓴다.
   - 구글 resolver: 캐시 적중, 만료, 404.
   - 좌표 캐시 만료 삭제.
3. iOS 시뮬레이터 빌드가 성공한다: `flutter build ios --simulator --debug --dart-define-from-file .env`. 오래 걸리므로 `hc run --bg --rm --no-notify --name build-ios --cwd <저장소> -- <명령>`으로 돌리고 `hc wait build-ios`로 기다린다.
4. 보고 내용: 바꾼 파일 목록, 테스트 결과, 설계와 다르게 한 부분과 그 이유, 남은 문제.
