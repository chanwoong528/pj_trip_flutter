# v3 디자인 적용 내역 (DESIGN_SPEC.md 항목별)

확인: `flutter analyze` 0 issues, `flutter test` 100개 통과, iOS 시뮬레이터(iPhone 17 Pro) 라이트·다크 스크린샷 `docs/ux/screens/v3-{home,map,search,detail,create}-{light,dark}.png`.

## 1. 기반
| 항목 | 처리 | 위치 |
|---|---|---|
| Pretendard 번들 400/500/600/700 | ✅ v1.3.9 static OTF 4종 + OFL 라이선스 | `assets/fonts/`, `pubspec.yaml` |
| google_fonts 제거 | ✅ 의존성 삭제(다른 사용처 없음) | `pubspec.yaml` |
| 한글 자간·줄높이 | ✅ 제목 -0.4~-0.6 / 1.3, 본문 -0.2 / 1.4 | `AppTextStyles` |
| 리플 제거 | ✅ `NoSplash`, highlight·splash·hover 투명. 누르면 6% 어둡게(버튼 overlay, `Pressable`), 사진 카드는 0.98 축소 | `app_theme.dart`, `app_buttons.dart` |
| 아이콘 | ✅ CupertinoIcons 위주, 가로 ellipsis, 뒤로 `chevron_back`(전역 `actionIconTheme`). 기간 스테퍼만 `Icons.remove_rounded/add_rounded`(테스트가 찾는 아이콘, 스펙 허용 `_rounded`), 상태칩 `link_off_rounded` | 전 화면 |
| 테두리 카드 금지 | ✅ Card·외곽선 제거, 배경색 차이·여백·0.5pt divider | 전 화면 |
| 그림자 | ✅ 지도 위 떠 있는 것만 `AppShadows.floating`(0 4 16 8% + 0 1 3 6%), 지도 위 패널은 위로 진 `panel` | `AppShadows` |

## 2. 토큰
| 항목 | 처리 |
|---|---|
| 색 11종 라이트·다크 | ✅ `AppColors`(ThemeExtension, `AppColors.of(context)`). 추가: handle(#D1D6DB/#3A3A44), snackbarBg(#191F28/#3A3A44), pill 선택색(다크 반전) |
| 글자 크기 6종 | ✅ largeTitle/title/headline/body/sub/caption + 파생(cityTitle 22, rowTitle 16, fieldLabel 13/500, badgeNumber 13/700, button) |
| 간격 4~24, 좌우 20 | ✅ `AppSpacing` |
| 반경 14/16/24/999 (+20) | ✅ `AppRadius` |
| 지도 마커처럼 Theme 밖에서 쓰는 원색 | `AppPalette`(primary, danger, white…) |
| 하드코딩 금지 | ✅ 화면 코드의 색·크기는 토큰만 사용. 썸네일 그라데이션 6종·사진 스크림도 `AppGradients` |

## 3. 공통 컴포넌트
| 항목 | 처리 | 위치 |
|---|---|---|
| PrimaryButton 56/16/17-600 | ✅ (테스트가 주 버튼을 `ElevatedButton`으로 찾아 내부는 ElevatedButton, 그림자 0) | `app_buttons.dart` |
| WeakButton / small 34·14·14-600 | ✅ | `app_buttons.dart` |
| TextButton primary 15/600 | ✅ 테마 | `AppButtonStyles.text` |
| 입력칸 bgGrouped·무테·14·52·포커스 1.5 primary, 라벨 위 13/500 | ✅ 테마 + `FieldLabel`. 글자 수 카운터는 숨김(제한은 유지) | `app_theme.dart`, `FieldLabel` |
| Pill 칩 36·좌우14·선택 반전 | ✅ `PillChip`(내부 ChoiceChip — 테스트가 ChoiceChip으로 찾음). 지도 TabBar 밑줄 제거, TabController는 유지 | `pill_chip.dart` |
| 리스트 행 20/14 + inset divider | ✅ `Pressable` + `InsetDivider` | `app_surfaces.dart` |
| 시트 손잡이 36×4, 상단 패딩 12, 반경 24 | ✅ | `bot_sheet_frame.dart` |
| 스낵바 | ✅ floating, #191F28/#3A3A44, 흰 15, 반경 14, 액션 #64A8FF. 오류는 같은 모양 + 빨간 느낌표 아이콘 | `showAppSnackBar` |
| 다이얼로그 반경 20, 하단 가로 2버튼 48 | ✅ `DialogButtonRow`(취소 bgGrouped, 확인 primary/danger). 삭제·변경 버리기·정보 수정·백업 가져오기 모두 적용 | `app_buttons.dart` |

## 4. 화면
| 화면 | 항목 | 처리 |
|---|---|---|
| 홈 | 큰 제목 "여행" 26/700 + 가로 ellipsis, 그림자·색 변화 없음 | ✅ l10n `homeTitle` 추가(ko "여행" / en "Trips") |
| 홈 | 나의 여행 행: 썸네일 56/16(도시 사진 매칭 또는 해시 그라데이션 6종 + 첫 글자), 제목 17/600, 부제 14 textSub, ellipsis textMuted | ✅ 날짜 문구는 기존 형식("12월 20일 – 12월 21일") 유지. 밀어서 공유·삭제 유지 |
| 홈 | 추천 여행지 150×200 반경 20, 왼쪽 20부터 | ✅ CarouselSlider(테스트 의존) 설정으로 왼쪽 정렬·확대 없음·무한 스크롤 없음 |
| 홈 | 하단 고정 PrimaryButton "새 여행 만들기", 확장 FAB 제거 | ✅ l10n `createNewTrip` 추가. 위쪽 24 페이드, 리스트 하단 여백 확보 |
| 홈 | 빈 상태 ✈️ 48 + 17/600 + 14 | ✅ 기존 문구(noTrips, heroSubtitle) 사용. 히어로 이미지 제거 |
| 지도 | 상단 떠 있는 바 52/16/그림자, [chevron][🔍 장소 검색][공유][ellipsis], 아이콘 22·터치 44 | ✅ |
| 지도 | 마커 26, primary + 흰 숫자 13/700 + 흰 테두리 2 + 그림자 | ✅ |
| 지도 | 선: 선택 일차 primary 3pt | ✅ 다른 일차 마커·선은 **그리지 않음**(스펙의 "그리지 않거나" 쪽. 다른 일차 장소까지 다시 찾으면 API 호출이 늘어 흐름을 바꾸지 않았다). `markerOther` 토큰은 정의됨 |
| 지도 | 패널 surfaceElevated·상단 24·위 그림자·손잡이, 제목 20/700 + "2일 · 장소 1곳", 펼치기 chevron | ✅ 손잡이 영역을 위/아래로 밀어도 펼치기/접기 |
| 지도 | 일차 Pill 줄 + "+" pill | ✅ 최대 일차면 "+" 비활성 |
| 지도 | 장소 행: 배지 24(primaryWeak/primary 13/700), 제목 16/600, 부제 13 textMuted, `line_horizontal_3` | ✅ |
| 지도 | 빈 일차 15 textSub + WeakButton 2개 | ✅ |
| 지도 | 로고 가림 금지 | ✅ 아래 모서리에 아무것도 올리지 않음(스크린샷 확인) |
| 지도 | 다크 모드 상태 표시줄 | 추가: 지도는 밝아서 지도 화면·여행 만들기에서는 상태 표시줄 글자를 어둡게 고정 |
| 검색 | chevron + 입력칸(bgGrouped, 🔍 안쪽) 한 줄, "담을 일차" Pill 줄 | ✅ 입력칸 높이는 헤더용 44(일반 입력칸 52와 구분), 지우기(x) 버튼 추가 |
| 검색 | 결과 리스트 행, 제목 16/600, 주소 13 textMuted, small WeakButton "N일차에 담기", "담음 ✓" textMuted 글자만 | ✅ |
| 검색 | 하단 "찾는 곳이 없나요? 지도에서 직접 찍기" TextButton 가운데 | ✅ Google 출처 표기 유지 |
| 상세/저장 시트 | 손잡이, 제목 20/700, 주소 14 textSub, ellipsis | ✅ |
| 상세 | PrimaryButton "길찾기"(아이콘) + TextButton "카카오맵/Google 지도에서 보기" | ✅ |
| 상세 | 라벨 위 입력칸, 방문 시간·일차 2열 bgGrouped 셀 | ✅ |
| 상세 | 저장: 변경 없으면 bgGrouped+textMuted, 있으면 Primary | ✅ (테스트가 `OutlinedButton`으로 찾아 위젯 종류는 두고 Primary 모양 적용) |
| 상세 | 밀어서 닫기 | 보완: 내용이 길어 스크롤되면 맨 위에서 60pt 이상 끌어내릴 때도 닫기 확인(기존 동작 유지용) |
| 저장 시트 | 같은 규칙 | ✅ [Weak 길찾기][Primary N일차에 추가] |
| 여행 만들기 | 떠 있는 검색 바(지도 바와 같은 모양), 후보 리스트 surfaceElevated 카드 16 | ✅ 뒤로 버튼을 바 안으로 합침 |
| 여행 만들기 | 시트: 도시명 22/700 + 국가 14, 여행 이름 입력, 기간 행(− N일 +, 원형 36 bgGrouped), 시작일 TextButton, PrimaryButton | ✅ 이 시트는 끌 수 없어 손잡이는 넣지 않음 |
| 데이터 출처 / 직접 핀 | 같은 토큰·행·버튼 | ✅ 카드 → 행+divider, 직접 핀 하단 패널(반경 24) + PrimaryButton |

## 5. 제약
| 항목 | 처리 |
|---|---|
| 흐름·기능·문구·Semantics 유지 | ✅ 테스트 100개 그대로 통과. 새 문구는 l10n 키 2개 추가뿐(homeTitle, createNewTrip) |
| 장소 저장 정책·Google 귀속·로고 | ✅ 변경 없음 |
| DB/서비스/store | ✅ 변경 없음 |
| 테마 모드 | `main.dart`의 `ThemeMode.dark` 고정 → `ThemeMode.system`(라이트·다크 확인을 위해) |

## 남은 점
- 팝업 메뉴(⋯)는 Material `PopupMenuButton`을 테마로 다듬은 것이다(테스트가 툴팁 '더보기' + 항목 글자로 찾음). iOS 네이티브 메뉴 느낌이 더 필요하면 별도 작업.
- 날짜·시간 선택기는 Material 기본(테마 색만 적용).
- Google 지도 자체는 다크 모드에서도 밝은 지도.
