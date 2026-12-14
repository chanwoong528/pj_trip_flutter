# 작업: 앱 아이콘 + 스플래시 화면 만들기 (Flutter 앱 pj_trip, 표시 이름 "Trip Scheduler")

지금은 Flutter 기본 아이콘과 빈 스플래시다. 앱 디자인(디자인 A "보딩패스")에 맞는 아이콘과 스플래시를 만든다.
디자인 기준: docs/ux/DESIGN_A.md, docs/ux/mockup-A-boarding-pass.html, lib/constant/app_theme.dart 를 먼저 읽는다.

## 디자인 방향
- 콘셉트: 여행 일정 = 보딩패스/항공권. 종이(paper) 바탕, 잉크(ink) 네이비, 코랄 포인트, 점선(티켓 절취선) 모티프.
- 색: ink #1C2740, paper #F6F1E7, ticket #FFFDF8, coral #E2553A, line #E3DACA. 다크: bg #121826, coral #FF7A5C.
- 아이콘: 작은 크기(29~60pt)에서도 읽히는 단순한 형태 하나. 글자(특히 한글) 넣지 않는다. 그라데이션·그림자·사진풍 금지. 2000년대 안드로이드·머티리얼 기본 아이콘 느낌 금지. 예시 아이디어(강제 아님): 절취선과 노치가 있는 티켓 실루엣 안에 코랄 핀/경로 점선, 또는 ink 바탕에 paper 색 티켓.
- iOS 아이콘은 투명 금지, 모서리 라운드는 OS가 처리하므로 꽉 찬 정사각형으로.
- Android adaptive icon: foreground(안전영역 66% 안에 심볼) + background 단색.
- 스플래시: 단색 바탕(라이트 paper #F6F1E7 / 다크 #121826) 가운데 심볼 하나. 텍스트 없음(또는 브랜딩 이미지로 아주 작게만).

## 산출물
1. `assets/branding/` 아래 SVG 원본: icon.svg(1024), icon_foreground.svg(adaptive 전경, 1024, 투명 배경), splash.svg(심볼만, 투명 배경), 다크 스플래시용이 필요하면 splash_dark.svg.
2. 같은 폴더에 PNG 렌더링: icon.png(1024x1024, 불투명), icon_foreground.png(1024, 투명), splash.png(예: 768x768 투명), splash_dark.png(필요 시).
   - 렌더링 수단: 이 Mac에는 PIL·cairosvg·rsvg·ImageMagick 없음. Google Chrome 헤드리스(`"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --screenshot=... --window-size=1024,1024 --default-background-color=00000000 file.html`) 또는 `swift` 스크립트(CoreGraphics/AppKit)로 렌더링해 본다. 샌드박스 때문에 안 되면 SVG까지만 만들고 보고서에 그렇게 적는다.
3. `pubspec.yaml`: dev_dependencies에 `flutter_launcher_icons`, `flutter_native_splash` 추가, 각 설정 섹션 작성(iOS·Android, adaptive icon, 다크 모드 스플래시, Android 12 스플래시 포함, `remove_alpha_ios: true`). 생성 명령(`dart run ...`)은 네트워크가 필요하니 실행하지 말고 보고서에 정확한 명령을 적는다. 내가 실행한다.

## 범위·제약
- 수정 가능: assets/branding/**, pubspec.yaml(dev_dependencies와 두 설정 섹션만). 그 밖의 파일(lib/**, ios/**, android/** 포함)은 건드리지 않는다. 생성기가 ios/android를 고치는 건 내가 실행할 때 일어난다.
- git 커밋 금지. .env 읽거나 출력 금지.
- 끝나면 `${TMPDIR:-/tmp}/codex-report-pj_trip_flutter.md`에 보고: 만든 파일, 디자인 의도 2~3줄, 렌더링 성공 여부, 내가 실행할 명령.
