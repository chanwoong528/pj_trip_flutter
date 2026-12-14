# 디자인 스펙 v3 — "요즘 한국 앱" (토스·애플 지도 계열)

사용자 피드백: Codex 안(청록 Material)은 "2000년대 안드로이드 UI 같다". 원인: Material 기본 위젯 냄새(물결 리플, 확장 FAB, 세로 ⋮, 테두리 카드, 각진 아이콘, 탁한 청록, 글자 자간). 이번엔 **Material 티를 지운다**.
(Codex 안은 git stash `codex-visual-v2`에 보관. 쓰지 않는다.)

## 1. 기반
- 폰트: **Pretendard** 번들(assets/fonts, OFL). Regular 400 / Medium 500 / SemiBold 600 / Bold 700. GitHub orioncactus/pretendard 릴리스의 static OTF/TTF를 받는다. google_fonts(Poppins/Inter) 사용 제거.
- 한글 자간: 제목 -0.4 ~ -0.6, 본문 -0.2. 줄높이 1.4(본문), 1.3(제목).
- 리플 제거: `splashFactory: NoSplash.splashFactory`, `highlightColor: transparent`. 누름 피드백은 탭 시 배경 살짝 어둡게(pressed overlay 4~6%) 또는 scale 0.98.
- 아이콘: `CupertinoIcons` 또는 `Icons.*_rounded`. 세로 ⋮ 금지 → 가로 `CupertinoIcons.ellipsis`. 뒤로는 `CupertinoIcons.chevron_back`.
- 테두리(outline) 카드 금지. 구분은 배경색 차이·여백·얇은 divider로.
- 그림자는 지도 위 떠 있는 것에만: `0 4 16 rgba(0,0,0,0.08)` + `0 1 3 rgba(0,0,0,0.06)`.

## 2. 토큰 (lib/constant/app_theme.dart 한 파일)
| 토큰 | 라이트 | 다크 |
|---|---|---|
| bg | #FFFFFF | #17171C |
| bgGrouped (섹션 바탕, 입력칸) | #F2F4F6 | #26262D |
| surfaceElevated (시트, 떠 있는 바) | #FFFFFF | #202027 |
| text | #191F28 | #F9FAFB |
| textSub | #4E5968 | #B0B8C1 |
| textMuted | #8B95A1 | #6B7684 |
| divider | #E5E8EB | #2C2C35 |
| primary | #3182F6 | #3182F6 |
| primaryWeak (배경) | #E8F3FF | #1B2B44 |
| danger | #F04452 | #F04452 |
| markerOther (다른 일차) | #B0B8C1 | #6B7684 |

글자 크기: largeTitle 26/700, title 20/700, headline 17/600, body 15/400, sub 14/500, caption 13/400.
간격: 4·8·12·16·20·24. 화면 좌우 여백 20.
반경: 버튼·입력 14, 카드/썸네일 16, 시트 상단 24, 칩 999(pill).

## 3. 공통 컴포넌트
- **PrimaryButton**: 높이 56, 반경 16, primary 배경, 흰 글자 17/600. 하단 고정 CTA는 좌우 20, 아래 SafeArea+12.
- **WeakButton**: primaryWeak 배경 + primary 글자. 작은 버전 높이 34, 좌우 14, 14/600.
- **TextButton**: primary 글자 15/600, 배경 없음.
- **입력칸**: bgGrouped 채움, 테두리 없음, 반경 14, 높이 52, 포커스 시 primary 1.5px 테두리. 라벨은 칸 위 13/500 textSub.
- **Pill 칩(일차 탭 등)**: 높이 36, 좌우 14. 선택: text 색 배경(#191F28)+흰 글자(다크는 반전). 비선택: bgGrouped+textSub. 가로 스크롤, 간격 8. TabBar 밑줄/인디케이터 쓰지 않는다(TabController 동작은 유지해도 됨).
- **리스트 행**: 카드 아님. 좌우 20, 위아래 14, 행 사이 inset divider(왼쪽 텍스트 시작점부터).
- **시트**: 상단 손잡이 36×4 #D1D6DB 반경 2, 상단 패딩 12, 내용 좌우 20.
- **스낵바**: floating, #191F28(다크는 #3A3A44) 배경, 흰 글자 15, 반경 14, 액션은 #64A8FF.
- **다이얼로그**: 반경 20, 버튼은 하단 가로 2개(취소=bgGrouped, 확인=primary 또는 danger), 높이 48.

## 4. 화면
### 홈
- 상단: 큰 제목 "여행" 26/700(좌측), 오른쪽 가로 ellipsis 아이콘. AppBar 그림자/색 변화 없음.
- "나의 여행" 섹션 제목 20/700. 리스트 행: 썸네일 56×56 반경 16(도시 사진 매칭되면 사진, 아니면 여행 이름 해시로 고른 부드러운 그라데이션 6종 중 하나 + 첫 글자 흰색 20/700), 제목 17/600, 부제 14 textSub("12월 20일 – 21일 · 장소 1곳"), 오른쪽 ellipsis(textMuted). 카드 테두리·배경 박스 없음.
- "추천 여행지": 가로 스크롤 카드 150×200, 반경 20, 사진 + 아래 그라데이션, 흰 글자 도시명 20/700 + 영문 13. 좌측 여백 20부터 시작(가운데 확대 캐러셀 아님).
- 하단 고정 PrimaryButton "새 여행 만들기"(확장 FAB 제거). 리스트는 그 높이만큼 하단 여백.
- 빈 상태: 일러스트 대신 큰 이모지 ✈️ 48 + 제목 17/600 + 설명 14 textSub, 가운데.

### 지도
- 상단 떠 있는 바: surfaceElevated, 반경 16, 높이 52, 그림자. [chevron_back] [🔍 "장소 검색" textMuted 16] … [공유] [ellipsis]. 아이콘 22, 터치 영역 44.
- 마커: 지름 26, 선택 일차 = primary 채움 + 흰 숫자 13/700 + 흰 테두리 2 + 그림자. 다른 일차 = markerOther, 반투명 0.8, 숫자 흰색. 선(polyline): 선택 일차만 primary 3pt, 다른 일차는 그리지 않거나 markerOther 2pt 점선.
- 패널: surfaceElevated, 상단 반경 24, 위쪽 그림자, 손잡이. 머리: 여행 이름 20/700 + 부제 14 textSub("3일 · 장소 3곳"), 오른쪽 펼치기 chevron.
- 일차: Pill 칩 줄 + 끝에 "+" pill(아이콘만, bgGrouped).
- 장소 행: 번호 배지 24 원(primaryWeak 배경 + primary 숫자 13/700), 제목 16/600, 부제 13 textMuted, 오른쪽 순서 손잡이 `CupertinoIcons.line_horizontal_3` textMuted.
- 빈 일차: 가운데 "아직 담은 장소가 없어요" 15 textSub + WeakButton 2개 가로.
- kakao/Google 로고를 가리지 않는다.

### 장소 검색
- 상단: chevron_back + 입력칸(bgGrouped, 🔍 아이콘 안쪽) 한 줄. "담을 일차" Pill 칩 줄.
- 결과: 리스트 행(카드 아님). 제목 16/600, 주소 13 textMuted, 오른쪽 small WeakButton "N일차에 담기", 담은 뒤 "담음 ✓"은 textMuted 글자만.
- 하단 "찾는 곳이 없나요? 지도에서 직접 찍기" TextButton 가운데.

### 장소 상세 / 저장 시트
- 손잡이, 제목 20/700, 주소 14 textSub, 오른쪽 ellipsis.
- PrimaryButton "길찾기"(아이콘 포함), 그 아래 TextButton "카카오맵에서 보기".
- 입력칸들 위 라벨 스타일, 방문 시간·일차는 2열 bgGrouped 셀.
- 하단 저장 버튼: 변경 없으면 비활성(bgGrouped + textMuted), 있으면 Primary.

### 여행 만들기
- 지도 위 떠 있는 검색 바(지도 상단 바와 같은 스타일), 후보 리스트도 surfaceElevated 카드 반경 16.
- 시트: 도시명 22/700 + 국가 14 textSub, "여행 이름" 입력칸, "기간" 행(왼쪽 라벨, 오른쪽 − 3일 + : 원형 36 bgGrouped 버튼), "시작일 정하기(선택)" TextButton, 하단 PrimaryButton "여행 만들기".

### 데이터 출처 / 직접 핀
같은 토큰·리스트 행·버튼 규칙 적용.

## 5. 제약
- 흐름·기능·문구(테스트가 찾는 텍스트, Semantics)는 바꾸지 않는다. 장소 저장 정책, Google 귀속, 로고 가림 금지.
- DB/서비스/store 로직 변경 금지.
- 하드코딩 색·크기 대신 토큰만 쓴다.
