# 지도 마커 탭 동작 + 전날 마지막 장소 흐리게 표시 (사용자 결정, 2026-12-14)

사용자 원문
- "지도에 있는 아이콘을 눌렀을때에 액션도 추가해줘야할듯 뭐 길찾기 할거냐 이런느낌으로다가"
- "1일차의 마지막 장소가 2일차에서 희미하게 나와야 루트 짜기가 쉽지 않을까 ?"

## 현재 상태 (먼저 읽을 곳)
- 지도: `lib/components/map/trip_map.dart` → `map_kakao.dart`(kakao_map_sdk 1.3.1, `onPoiClick` 있음) / `map_google.dart`(Marker `onTap`).
- 마커: `lib/components/ui/marker_icon.dart`(분류 색 원 + 흰 아이콘 + 오른쪽 위 번호 배지, `anchorX/anchorY`).
- 핀 데이터: `lib/domain/map_pin.dart`(`MapPin`, `mapPinsOf`, `routeSegmentsOf`, `pinsDrawKey`).
- 화면: `lib/screens/screen_map.dart`. `selectedPins`, `tripCamera`(fitCameraToPoints), `onTapPlace(view)`(상세 시트), 상세의 길찾기는 `PlaceLinkTarget.ofPlace(...).directionsUri` → `onOpenMapUri`.
- 분류 모양: `lib/components/ui/place_category_badge.dart`(`PlaceCategoryLook`, `categoryLookFor`, `PlaceCategoryBadge`).
- 지금은 마커를 눌러도 아무 일이 없다(구글은 기본 InfoWindow 제목만 뜬다).

## 1. 마커를 누르면 빠른 동작 시트
- 마커(카카오 Poi 클릭 / 구글 Marker onTap)를 누르면 그 장소로 카메라를 옮기고 작은 바텀시트를 띄운다.
- 시트 구성(위→아래)
  - 분류 배지(`PlaceCategoryBadge`) + "① 제목"(목록과 같은 원문자 번호) + 오른쪽에 방문 시간(있을 때만, 모노).
  - 보조 줄: 분류 이름 · 주소(목록 부제와 같은 규칙)
  - 버튼: 주 버튼 **[길찾기]**(상세 시트와 같은 directionsUri, 없으면 숨김) / 보조 **[자세히 보기]**(기존 `onTapPlace(view)` 상세 시트로 교체 열기).
- 구글 지도의 기본 InfoWindow는 없앤다(시트가 대신한다).
- 시트는 기존 BotSheetFrame/버튼 컴포넌트 스타일을 따른다. 새 디자인 요소를 만들지 않는다.
- 접근성: 시트 제목은 header, 버튼 라벨은 l10n(ko/en). 마커 자체는 지도 SDK라 Semantics를 줄 수 없으니 목록이 대안이다(그대로).

## 2. 전날 마지막 장소를 흐리게
- 2일차 이상을 볼 때, **바로 앞 일차**의 마지막 장소(지도에 그릴 수 있는 좌표가 있는 것 중 순서가 가장 뒤)를 흐린 마커로 그린다. 앞 일차에 그릴 장소가 없으면 그리지 않는다(더 앞 일차는 찾지 않는다).
- 흐린 마커: 같은 MarkerIcon 모양이되 불투명도 약 45%, 번호 배지 대신 "전날"을 뜻하는 표시(예: 배지에 `D1`처럼 그 일차 번호, 또는 배지 없음 — 둘 중 더 읽기 쉬운 쪽을 고르고 이유를 보고서에 적는다).
- 흐린 마커에서 오늘 1번(그릴 수 있는 첫 핀)까지 **흐린 점선 또는 반투명 선**을 잇는다(오늘 경로선보다 확실히 약하게). 카카오 PolylineStyle 두께는 정수(UInt)만 — 소수 금지(주석 참고).
- 일차 기본 카메라(`tripCamera`)는 흐린 점도 포함해 맞춘다(오늘 장소가 하나도 없으면 흐린 점 + 여행지 기준).
- 흐린 마커를 누르면 1번과 같은 시트를 띄우되 제목 위에 "1일차 마지막 장소" 같은 안내를 붙이고, [자세히 보기]는 그 장소의 상세(그 일차 기준)를 연다.
- 정책: 좌표 사용 규칙은 그대로(`drawablePointOf` — 카카오 좌표는 카카오 지도만, 구글은 구글만). 앞 일차 장소도 이미 화면이 해석 중인 provider를 재사용하고 새 API 호출을 늘리지 않는다. 앞 일차 해석 결과가 아직 없으면 같은 `placeResolutionProvider`를 watch해서 얻는다(이미 캐시/요청 규칙이 있음 — 중복 요청이 생기지 않는지 확인).
- `pinsDrawKey`/다시 그리기 키에 흐린 핀도 반영한다.

## 제약
- 새 패키지 금지. 커밋 금지. 저장소 밖 수정 금지. 에이전트 추가 생성 금지.
- 시뮬레이터 앱(hc 터미널 "app")은 건드리지 않는다. 검증은 테스트로.
- 사용자 전역 규칙: 의미 있는 이름, `on` 접두사 핸들러, 상수화, 접근성, 조기 반환.
- 끝나는 조건
  - `flutter analyze` 0, `flutter test` 전부 통과.
  - 새 테스트: 전날 마지막 핀 고르기 순수 함수(앞 일차 없음/좌표 없음/공급자 불일치/정상), 흐린 핀 포함 카메라·draw key, 빠른 동작 시트 위젯(길찾기 있음/없음, 자세히 보기 콜백, 전날 안내 문구).
  - 보고서 `${TMPDIR}/report-marker-action.md`: 바꾼 파일, 흐린 마커 배지 선택 이유, 남은 문제.
