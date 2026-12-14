# 작업: UI 완성도 올리기 (디자인 A "보딩패스" 유지, 홈 화면 중심)

## 배경
- 지금 디자인은 디자인 A "보딩패스"다. 스펙: docs/ux/DESIGN_A.md, 시안: docs/ux/mockup-A-boarding-pass.html, 토큰: lib/constant/app_theme.dart.
- 현재 화면 스크린샷: docs/ux/screens/a-{home,map,search,detail,create}-{light,dark}.png. 먼저 이미지들을 열어 보고 시작한다.
- 사용자 피드백: **"밋밋하다."** 보딩패스 콘셉트가 화면에서 더 드러나야 한다.
- 주의: 예전에 디자인을 통째로 갈아엎은 시도(머티리얼 기본 느낌, 청록 테마)는 "2000년대 안드로이드 같다"며 거절됐다. 새 테마를 만들지 말고 **디자인 A의 색·폰트·모티프 안에서** 완성도를 올린다.
- 새 스플래시(비행기가 절취선을 자르는 애니메이션, lib/screens/screen_splash.dart)와 앱 아이콘이 생겼다. 앱 화면도 이 브랜드와 이어지는 느낌이면 좋다.

## 1순위: 홈 화면 (lib/screens/screen_home.dart, lib/components/ui/travel_card.dart, home_carousel.dart)
밋밋함을 없애는 게 목표. 아이디어(전부 할 필요 없음, 판단해서 고르기):
- 내 여행 카드를 진짜 탑승권처럼: 본권 + 절취선 + 꼬리표(stub), 출발지/도착지 코드(예: SEL ✈ PUS, lib/utils/city_code.dart 이미 있음), DATE·DAYS·STOPS 같은 항목 라벨, 바코드/좌석 느낌의 장식 1개 정도.
- 빈 상태(여행 없음)를 더 매력적으로: 점선 비행 경로·스탬프 등 스플래시와 이어지는 일러스트를 CustomPainter로. 다음 행동("새 여행 만들기")이 분명하게.
- 추천 여행지 캐러셀: 출발 안내판(departure board)·수하물 태그 같은 여행 소품 모티프를 가볍게.
- 헤더 타이포 위계 강화(디자인 A의 Gowun Batang·IBM Plex Mono 활용), 섹션 간 리듬감.
- 미세한 모션 1~2개(카드 등장 stagger, 누를 때 살짝 눌림 등). 과하지 않게, `MediaQuery.disableAnimations`면 생략.

## 2순위: 나머지 화면 다듬기 (지도·일정, 검색, 상세 시트, 여행 만들기)
- 홈에서 만든 모티프를 일관되게 이어받는다(카드 모양, 라벨 스타일, 점선).
- 간격·정렬·글자 크기·대비 정돈. 라이트/다크 둘 다.
- 기능·흐름은 바꾸지 않는다(UX 결정 docs/ux/README.md A1~A11, B1~B6 유지).

## 제약
- 수정 가능: lib/screens/**, lib/components/**, lib/constant/app_theme.dart, lib/l10n/app_ko.arb·app_en.arb(문구 추가 시 두 언어 모두), test/**(UI 변경으로 깨지는 기대값만 최소 수정). 
- 수정 금지: lib/db/**, lib/services/**, lib/store/**(상태·데이터 로직), ios/**, android/**, pubspec.yaml. 새 패키지 금지. 커밋 금지. .env 읽기·출력 금지.
- 접근성: 기존 Semantics 라벨·버튼 역할 유지, 터치 영역 44pt 이상, 텍스트 대비 WCAG AA.
- 장식은 CustomPainter나 기본 위젯으로. 이미지 에셋을 새로 만들면 assets/ 아래에 두고 pubspec 수정이 필요하다고 보고서에 적는다(직접 수정 금지).
- 매직넘버는 이름 있는 상수로. 기존 코드 스타일(hooks, riverpod) 따름.
- flutter test·analyze·gen-l10n은 샌드박스에서 못 돌 수 있다. 못 돌리면 그렇다고 적어라. Claude가 돌리고 시뮬레이터에서 확인한다.

## 보고
`${TMPDIR:-/tmp}/codex-report-pj_trip_flutter.md`에: 화면별로 바꾼 점, 디자인 의도, 바꾼 파일, arb 키 추가 여부, 확인 못 한 것.
