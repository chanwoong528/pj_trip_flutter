# 디자인 A "보딩패스" 구현 기록

기준: `docs/ux/DESIGN_A.md`, 시안 `docs/ux/mockup-A-boarding-pass.html`.
최종 스크린샷: `docs/ux/screens/a-{home,map,search,detail,create}-{light,dark}.png` (iOS 시뮬레이터).

검증: `flutter analyze`에서 이슈 0건, `flutter test` 107개 모두 통과(새 `test/city_code_test.dart` 포함).

## 처리 표

| 항목 | 스펙 | 처리 | 파일 |
|---|---|---|---|
| 폰트 | Gowun Batang Regular/Bold, IBM Plex Mono Medium/SemiBold (OFL) | google/fonts에서 받아 번들하고 라이선스 동봉, pubspec 등록 | `assets/fonts/*`, `pubspec.yaml` |
| 색 토큰 | bg·bgDeep·ticket·ink·inkSub·inkMuted·line·lineStrong·coral·coralWeak (라이트/다크) | `AppColors`를 A 이름과 값으로 교체. 옛 필드명은 전부 새 이름으로 바꿈(text→ink, surfaceElevated→ticket 등). `onInk`=bg, `onCoral`=흰색 | `lib/constant/app_theme.dart` 외 전체 |
| mapWater | 라이트 #CFDCE0 | 쓰는 곳이 없어 추가 안 함(지도는 SDK가 그림) | — |
| 글자 | 명조 제목 24~30, 모노 라벨 10~11 / 자간 1.5~2, 본문 Pretendard 15/13 | `largeTitle`(명조 30), `panelTitle`(명조 24), `cityTitle`(명조 22), `monoCode` 26, `monoLabel` 10, `monoLabelLarge` 11, `monoChip` 12, `monoTime` 12, `badgeNumber`(모노 13/600) 추가. 모노 글꼴에 한글이 없으면 Pretendard로 대체 | `app_theme.dart` |
| 반경 | 티켓 18, 버튼 16, 칩 10, 시트 26 | `AppRadius.ticket` 18, `card` 16, `chip` 10, `sheet` 26, 떠 있는 바·입력 `control` 14 | `app_theme.dart` |
| 그림자 | 티켓 `0 1 0 .08`, 떠 있는 요소 `0 4 14 .12` (ink 기반) | `AppShadows.ticket`, `floating`, `panel` | `app_theme.dart` |
| TicketCard | SEL/서울 → 도착 코드, 점선과 비행기 화살표, 절취선, 노치, DATE/DAYS/STOPS, D-day 도장 | 구현함. 화살표는 다가오는 여행이면 coral, 아니면 ink. 도장: 출발 전·여행 중 `D-n`/`D-DAY`(coral), 끝난 여행 `DONE`(inkMuted), 시작일이 없으면 도장 없음. ⋯ 메뉴는 카드 오른쪽 위에 두고 Semantics 라벨(기존 요약)은 그대로. 여행 이름이 여행지와 다를 때만 위쪽에 명조로 표시 | `lib/components/ui/travel_card.dart`, `dashed_line.dart` |
| 도시 코드 | IATA 표 → 영문 앞 3글자 → 한글 앞 2글자 | `cityCodeOf()`와 `kDepartureCityCode`. "부산광역시", "Paris, France"처럼 접미사가 붙은 이름도 찾음 | `lib/utils/city_code.dart`, `test/city_code_test.dart` |
| PrimaryButton | ink 배경, bg 글자, 56, 반경 16, "＋" | 스타일 교체. 홈 CTA는 ＋ 아이콘 + "새 여행 만들기"(문구 유지). 다이얼로그 확인 버튼도 ink | `app_theme.dart`, `screen_home.dart` |
| 일차 칩 | 모노 "DAY 01", 선택 ink / 비선택 lineStrong 1.5 테두리, 반경 10, 높이 34, 점선 "+" | 지도 패널: "DAY 01 · 12.20"(시작일이 있을 때). Semantics는 기존 "1일차 (12. 20.)". "+"는 점선 테두리 | `pill_chip.dart`, `screen_map.dart`, `utils/trip_label.dart` |
| 일차 칩(검색·저장 시트) | — | 모양만 A로 바꾸고 글자는 기존 "1일차 (…)" 유지. `DayChoiceChips` 테스트가 "30일차" 글자를 찾기 때문(승인받은 두 테스트 외에는 바꾸지 않음) | `day_choice_chips.dart` |
| 타임라인 행 | 40px 시각 열(없으면 --:--)과 세로 점선, ① 번호, 제목 15/600, 부제 12(메모 · … / 주소) | 구현함. 끝난 행에는 점선 없음. 연결 안 된 장소는 "위치를 다시 연결해 주세요 · 메모 · …". ⑳를 넘는 번호는 "(21)" | `list/list_places.dart` |
| 지도 마커 | 지름 28, coral, 흰(bg) 테두리 3, 모노 13 | 구현함. 지도가 다크 모드에서도 밝아 라이트 원색 사용 | `marker_icon.dart` |
| 경로선 | ink 2.5 점선(6,6) | 구글: ink 점선(6,6), 굵기 3(정수만 받음). 카카오: ink 실선 2.5(카카오 Polyline에 점선 옵션이 없음) | `map_google.dart`, `map_kakao.dart` |
| 다른 일차 마커 | lineStrong 회색 | 앱이 선택한 일차만 그리므로 해당 없음 | — |
| 지도 상단 바·검색 입력 | ticket, 반경 14, 높이 48, 떠 있는 그림자 | `FloatingSurface` 반경 14, `floatingBarHeight` 48. 입력칸은 ticket 채움과 line 테두리, 포커스 시 ink | `app_surfaces.dart`, `app_theme.dart` |
| 패널 | bg, 상단 26, 명조 24와 "PUS · 3 DAYS" | 구현함. 기존 부제 "N일 · 장소 N곳"은 모노 라벨의 semanticsLabel로 옮김 | `screen_map.dart` |
| 시트 | bg 바탕, 손잡이, 명조 22, 라벨 모노, 상세 "STOP 02 · DAY 01", 길찾기 = ink | 구현함(상세·저장·검색결과 시트, 만들기 시트). 만들기 시트 위에 "SEL → TYO" 모노 라벨 | `bot_sheet_*.dart`, `screen_travel.dart` |
| 입력칸 위 라벨 | "라벨 모노" | Pretendard 13/500 유지. 라벨이 한글("내가 부를 이름" 등)이라 모노에서는 대체 글꼴로 그려지고, 자간을 넓히면 읽기 어려워짐 | `app_buttons.dart`(그대로) |
| 검색 결과 행 | 제목 16/600, 주소 13 inkMuted, '담기' coralWeak pill | 토큰 교체로 적용(WeakButton small = coralWeak, coral, pill) | `screen_search.dart`, `app_theme.dart` |
| 스낵바 | ink 배경, bg 글자, 액션 coral | 구현함. 오류 아이콘은 danger | `app_theme.dart`, `app_surfaces.dart` |
| 빈 상태 | 점선 테두리 빈 티켓 + 기존 문구 | 구현함("계획된 여행이 없습니다" + 기존 안내문) | `screen_home.dart` |
| 홈 머리 | "MY TRIPS · N" + 명조 "나의 여행" | 구현함. "나의 여행" 섹션 제목은 머리와 겹쳐 뺐고, "추천 여행지"는 명조 20. 추천 카드는 명조 도시명 + "SEL · SEOUL" 모노 | `screen_home.dart`, `home_carousel.dart` |
| 썸네일 그라데이션 | — | A 카드에는 썸네일이 없어 `AppGradients.thumbnails`와 썸네일 위젯을 지움 | `travel_card.dart`, `app_theme.dart` |

## 테스트 기대값 변경 (헤드 승인)

- `test/home_travel_test.dart` TravelCard: `'3일 · 장소 2곳'`과 `textContaining('장소 2곳')`을 DAYS `'3일'`, STOPS `'2곳'`으로 바꿈. 카드 Semantics 라벨은 기존 요약 그대로.
- `test/components_test.dart` ListPlaces: `'10:00 · 전망대'`를 시각 열 `'10:00'`과 부제 `'메모 · 전망대'`로 바꿈.

## l10n 추가

`dayChip`, `myTripsCode`, `ticketDate/Days/Stops`, `ticketStopCount`, `ticketDone`, `ticketDDay`, `ticketDDaySemantics`, `ticketDoneSemantics`, `panelCode`, `stopCode`, `departureCity` (ko, en).
`ticketDDaySemantics`와 `ticketDoneSemantics`는 정의만 했고 아직 쓰는 곳이 없음(카드 Semantics 라벨을 바꾸지 않기 위해).

## 남은 것 · 메모

- Gowun Batang은 pyftsubset으로 KS X 1001 완성형 2,350자 + ASCII + 기본 문장부호만 남김(각 약 8MB → 1.3MB). 완성형 밖 한글(예: 똠, 햏)이 도시명에 오면 시스템 글꼴로 대체됨. Regular(400)는 지금 쓰는 곳이 없음.
- 홈 하단 버튼: 스크롤 하단 여백(버튼 + SafeArea + 16)과 위쪽 24px bg 페이드는 이미 있었음. 처음 화면에서 추천 카드 아래가 가리는 것은 스크롤 시작 위치 때문이고, 끝까지 내리면 다 보임. 덤으로 스크롤한 내용이 상태 표시줄 밑으로 들어가 시계와 겹치던 것을 위쪽 SafeArea로 막음.
- 빈 상태(여행 0개)와 스낵바는 앱 데이터를 지울 수 없어 시뮬레이터에서 보지 못했고, 코드와 위젯 테스트로만 확인함.
- 카카오 지도 경로 점선은 Route 레이어의 패턴 이미지로 바꿔야 가능함(이번 범위 밖).
