# 디자인 A "보딩패스" 구현 스펙

사용자가 3안 중 A를 골랐다. 시안: docs/ux/mockup-A-boarding-pass.html (HTML, 홈 + 지도 패널 두 화면. 색·크기·간격의 기준).
지금 작업 트리(Pretendard·토큰·공통 컴포넌트 v3)를 바탕으로 **토큰과 컴포넌트 모양을 A로 바꾼다**. 흐름·기능·문구·Semantics·테스트가 찾는 텍스트는 유지.

## 콘셉트
여행 = 탑승권. 종이 질감 베이지 바탕, 잉크 네이비 글자, 코럴 포인트 한 색. 도시명은 명조(Gowun Batang), 코드·날짜·숫자 라벨은 모노(IBM Plex Mono), 본문은 Pretendard 유지.

## 폰트 (assets/fonts에 번들, OFL)
- Gowun Batang Regular/Bold (github.com/google/fonts ofl/gowunbatang)
- IBM Plex Mono Medium/SemiBold (ofl/ibmplexmono)
- Pretendard 기존 유지

## 토큰
| 토큰 | 라이트 | 다크 |
|---|---|---|
| bg (화면 바탕, 종이) | #F6F1E7 | #121826 |
| bgDeep (바깥·지도 패널 뒤) | #E9E1D2 | #0C111C |
| ticket (카드 면) | #FFFDF8 | #1B2336 |
| ink (본문) | #1C2740 | #F3EEE3 |
| inkSub | #4A5468 | #B9C0CF |
| inkMuted (라벨) | #8A8270 | #7D8597 |
| line (점선·구분) | #E3DACA | #2A3348 |
| lineStrong | #CFC5B0 | #3A4560 |
| coral (포인트) | #E2553A | #FF7A5C |
| coralWeak | #FBE3DC | #3A2220 |
| mapWater | #CFDCE0 | — |
라벨(모노) 10~11px, letterSpacing 1.5~2, 대문자. 명조 제목 24~30 Bold. 본문 Pretendard 15/13.
반경: 티켓 18, 버튼 16, 칩 10, 시트 상단 26. 그림자: 티켓 `0 1 0 rgba(28,39,64,.08)`, 떠 있는 요소 `0 4 14 rgba(28,39,64,.12)`.

## 컴포넌트
- **TicketCard**(홈 여행 카드): 위: 왼쪽 출발 코드(모노 26 SemiBold) + 도시명 11, 가운데 점선 + 비행기 화살표(코럴), 오른쪽 도착 코드. 출발은 "SEL / 서울" 고정(홈 기준, 상수로), 도착은 여행지 코드. 가운데 가로 점선(2px dashed line) + 양 끝 반원 노치(bg 색 원으로 잘린 느낌). 아래: DATE / DAYS / STOPS 모노 라벨 + 값, 오른쪽에 D-day 도장(코럴 테두리 pill, -6도 회전, 시작일 있을 때만; 지난 여행은 "DONE" inkMuted). ⋯ 메뉴는 카드 오른쪽 위 작은 아이콘 또는 길게 누르기 대신 기존 메뉴 버튼 유지(Semantics 유지).
- **도착 코드**: 도시 영문명 → IATA 도시 코드 표(서울 SEL, 부산 PUS, 제주 CJU, 도쿄 TYO, 오사카 OSA, 다낭 DAD, 파리 PAR, 런던 LON, 뉴욕 NYC, 방콕 BKK, 타이베이 TPE, 홍콩 HKG, 싱가포르 SIN …). 없으면 영문 이름 앞 3글자 대문자, 영문 없으면 한글 도시명 앞 2글자. lib/utils/city_code.dart + 테스트.
- **PrimaryButton**: ink 배경, bg 색 글자, 높이 56, 반경 16. 문구 앞에 "＋". 홈 CTA 문구는 "새 여행 만들기" 유지(테스트 문구 유지가 우선, 시안의 '발권하기'는 쓰지 않음).
- **일차 칩**: 모노 "DAY 01" 형식(라벨은 l10n로: ko도 DAY 01 표기 OK, Semantics는 기존 '1일차' 유지). 선택: ink 배경 + bg 글자, 비선택: lineStrong 1.5 테두리 + inkSub. 반경 10, 높이 34. '+'는 같은 모양 점선 테두리.
- **일정 타임라인 행**(지도 패널 장소 목록): 왼쪽 40px 열에 방문 시각(모노 12, 없으면 "--:--") + 아래로 점선 세로줄(마지막 행 제외), 오른쪽에 "①"처럼 원문자 번호 + 제목 Pretendard 15/600, 부제 12 inkMuted(메모 있으면 "메모 · …", 없으면 주소). 순서 손잡이 아이콘은 오른쪽 inkMuted 유지.
- **지도 마커**: 원 지름 28, coral 채움, 흰(bg) 테두리 3, 모노 숫자 13 SemiBold 흰색. 다른 일차 = lineStrong 회색 채움. 선택 일차 경로선 = ink 2.5pt 점선(6,6). 다른 일차 선은 그리지 않음.
- **지도 상단 바 / 검색 입력**: ticket 색, 반경 14, 높이 48, 떠 있는 그림자, inkMuted placeholder.
- **패널**: bg 색, 상단 반경 26, 머리: 도시명 명조 24 Bold + 오른쪽 모노 라벨 "PUS · 3 DAYS".
- **시트(상세·저장·만들기)**: bg 바탕, 손잡이, 제목 명조 22, 라벨 모노. 상세 상단에 작은 "STOP 02 · DAY 01" 모노 라벨. 주 버튼(길찾기) = ink PrimaryButton.
- **검색 결과 행**: 제목 Pretendard 16/600, 주소 13 inkMuted, '담기' = coralWeak 배경 + coral 글자 작은 pill.
- **스낵바**: ink 배경, bg 글자, 액션 coral.
- **빈 상태**: 비어 있는 티켓 모양(점선 테두리 카드) 안에 "아직 발권한 여행이 없어요" 등 기존 문구.

## 제약
- 흐름·기능·문구·Semantics·저장 정책·지도 로고 가림 금지 그대로. DB/서비스/store 로직 변경 금지.
- 토큰만 사용(하드코딩 색 금지). 다크 모드도 같은 위계.
