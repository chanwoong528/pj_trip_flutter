# 여행 일정 앱 개발 인수인계

2026년 12월 16일 기준 기본 브랜치는 `main`이다. 홈은 `My Trips` 티켓을 눌러 일정 지도를 여는 구조를 유지한다. 핵심 흐름은 **일차별 동선 짜기 → 예약 시간 확인 → 일행에게 공유 → 받은 링크로 길찾기**다. 여행 일기와 추억 앨범은 사진을 보며 선택해서 여는 기능이다.

## 2026년 12월 16일 개선분

기존 티켓 홈에서 **장소 후보 → 일차별 동선 → 시간표 → 길찾기 공유** 순으로 확인하면 된다. 공유는 그때 보낸 글과 이미지로 끝난다. 실시간 공유, 위치 전송, 백그라운드 추적은 사용하지 않는다. 일행에게 변경 사항을 알리려면 수정한 내용을 다시 보낸다.

| 확인할 동작 | 기대 결과 |
| --- | --- |
| 지도 초기화 실패 → 새 여행 만들기 → 장소 목록으로 시작 | 도시를 먼저 정하지 않아도 된다. 두 곳을 확인하고 나갔다 들어오면 **작성 중인 여행**에서 다시 연다. 새 여행에 바로 넣지 않은 목록은 생성 후 해당 여행의 후보가 된다. |
| 지도 ⋯ → 장소 후보 보관함 → 위치 연결하고 동선 짜기 | 같은 장소가 있으면 시각이 달라도 중복을 알려 준다. 2일차부터 추가한다면 선택창과 미리보기에도 실제 일차와 날짜가 표시된다. 예약일과 숙소를 지정한 뒤 날짜별로 확인한다. 저장 도중 다른 일차가 바뀌면 일부 날짜만 추가되지 않는다. |
| 시간표 → 이동시간으로 일정 맞추기 → 출발·마감 설정 | 마지막 장소를 역으로 두고 20시 기차와 30분 여유를 입력하면 19시 30분까지 도착하는지 본다. 미방문 마지막 장소는 추가된 장소 뒤에 유지한다. 장소별 체류·영업시간과 휴무도 확인한다. |
| 동선 → 예약 시각은 지키고 순서만 다시 비교 | 기본 고정으로 찾지 못한 대안이 있을 때만 노출한다. 적용해도 사용자가 직접 바꾸지 않은 기본 자물쇠는 다음 편집에서 유지된다. |
| 여행 모드 → 늦어졌어요 → +20분 | 다음 미방문 장소의 예상 도착 시각을 20분 늦춰 남은 일정만 계산한다. 이미 늦은 첫 약속은 경고하고 다음 충돌은 계속 검사한다. 저장 직후 복원과 다른 편집이 있을 때 복원 차단을 확인한다. |
| 일정 공유 → 한 곳만 → 복사 → 코스 받기 | 선택한 지도 링크가 정확히 하나다. 장소와 시각은 모두 읽고 지정한 행에만 링크를 연결한다. 일정표 이미지의 링크 옵션은 기본 해제이고 장을 바꾸면 초기화한다. |
| 일기 사진 → 장소 연결 → 추억 앨범 | 같은 일차의 장소만 연결한다. 장소명으로 검색해 해당 사진을 열고 개인 ZIP 백업을 복원한 뒤에도 연결이 남는지 본다. 장소를 옮겨도 사진 자체는 원래 일차에 남는다. |
| 여행 돌아보기 → 방문 체크하지 않은 곳으로 새 일정 | 기간이 끝났거나 모든 일차의 방문을 마친 여행에서 요약한다. 미체크 장소가 있으면 새 일정에 이전 약속, 날짜, 일기, 사진이 따라오지 않는다. |

### 동선과 공유를 검증한 예시

- `test/route_schedule_test.dart`의 다섯 핀은 호텔 09시, 커피 픽업, 예약 장소 10시, 미술관, 점심 13시 순이다. 체류는 각 10·10·15·90·60분이다. 원래 순서의 총 직선거리는 2.82km, 예약 장소 도착은 9시 45분이다. 거리만 줄여 미술관부터 가면 10시 44분 도착이다. 시각을 유지하고 순서를 다시 탐색하면 호텔 → 예약 장소 → 미술관 → 커피 픽업 → 점심 순으로 1.36km, 9시 13분 도착이 나온다. 시속 4km 직선 도보를 가정한 예시다.
- 부산 하루 코스를 제목 **부산 겨울 바다**로 만들고 수정 시각과 앱 안내를 뺀 한국어 공유 본문을 비교했다. 길찾기 6개가 있으면 729자, 해운대역 한 곳만 고르면 208자다. 둘 다 6개 장소와 시각을 유지한다. 글자 수는 Dart `String.length` 기준이다.
- 직접 입력한 시간과 날짜 조건을 우선한다. 도보는 실제 길, 경사, 대기 신호가 빠진 추정치다. 실제 도착 시각은 보장할 수 없다. 날짜가 없으면 휴무 요일을 확정하지 않는다. 심야 영업과 임시 휴무는 지도에서 확인한다.

### 여러 날의 휴무 처리

시작일이 있는 여러 날의 코스는 가까운 곳끼리 나눈 뒤 휴무와 충돌하면 영업일을 다시 찾는다. 기존 첫 출발지, 숙소, 직접 입력한 예약과 지정한 일차를 보호한다. 각 날의 장소 수는 유지한다. 재배치 뒤에 다른 날에서 새로 충돌이 생기거나 충돌 일수가 줄지 않으면 원래 일정에 경고를 표시한다.

`test/course_plan_test.dart`는 월~수 사흘, 예약 3곳과 예약 없는 장소 3곳의 영업 여부 512가지를 전부 검사한다. 매 경우 여섯 가지 배치를 별도로 열거한 결과와 비교한다. 이 검증은 해당 조건의 배치 가능성에 대한 것이며 임의의 여행에서 최적 동선을 보장하지 않는다.

## 회사 컴퓨터에서 시작하기

아래 명령으로 원격 브랜치에 올라간 작업을 받는다. 아직 커밋·푸시하지 않은 작업과 로컬 빌드 결과는 다른 컴퓨터에 자동으로 나타나지 않는다. 로컬 작업이 있으면 먼저 보존한다.

```sh
git status --short --branch
git fetch origin
git switch main
git pull --ff-only origin main
flutter --version
flutter pub get
test -f .env || cp .env.example .env
flutter devices
BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter run --debug --dart-define-from-file=.env
```

- 검증 환경은 Flutter 3.44.9, Dart 3.12.2, Android 빌드용 JDK 17, Xcode 27.2다. 여러 기기가 보이면 마지막 명령에 `-d <기기 ID>`를 추가한다.
- 지도와 검색을 확인하려면 실행 전에 로컬 `.env`에 예시 파일의 카카오·구글 키를 채운다. Android는 빌드 시 파일 자체도 필요하다. `APP_SHARE_URL`은 선택 사항이다. 키와 서명 파일은 Git에 넣지 않는다.
- 오늘 확인한 iPhone 17 Pro는 iOS 26.2 시뮬레이터다. 홈에서 여행이 0건이면 빈 티켓이 뜬다. 기기별 SQLite에 저장하므로 Git으로 코드를 받아도 다른 기기의 일정은 나타나지 않는다.
- 이동 시간 조회는 `KAKAO_MOBILITY_API_KEY`, `GOOGLE_ROUTES_API_KEY`를 각각 설정한 구간에서 지원한다. 키가 없어도 직접 입력, 핀 간 직선 도보 추정, 일반 길찾기 링크를 시험할 수 있다. iOS의 Swift Package Manager에서는 위 명령의 위치 권한 플래그를 함께 사용한다.
- 일정은 사용자가 복사하거나 보내는 시점의 글·이미지로 공유한다. 이후 일정을 수정해도 받은 사람의 사본은 그대로다. 공유 글에는 장소별 카카오맵·Google 지도 링크를 담을 수 있다.

## 새 흐름 빠르게 확인하기

1. 홈 **코스 받기 → 부산 하루 코스로 체험하기**를 연다. 기존 DB에 예시 여행을 넣을 필요가 없다. 추천 순서에서 09시, 15시 30분, 18시 30분이 유지되고 직선거리 합계가 17.97km에서 13.26km가 되는지 확인한다. 저장하지 않고 돌아가도 된다.
2. **내 여행으로 만들기** 전에 장소를 하나 빼고 **코스 확인**을 다시 열어 선택을 되살린다. 원문을 붙여넣은 경우 원문도 다시 수정할 수 있다.
3. 지도 **일정 공유 → 코스 받는 법 함께 보내기 → 복사** 후 홈 **코스 받기 → 붙여넣고 확인**으로 돌아온다. 다른 기기에서는 앱 설치 없이도 메시지의 지도 링크를 열어 본다.
4. **장소 검색 → 여러 장소 한 번에 담기**에서 이름과 시각을 여러 줄로 넣고 선택한 날 끝에 추가되는지 확인한다. 위치가 빠진 곳은 연결한 후 동선을 비교한다.
5. 지도에서 다음 약속 옆 타이머를 누른다. 17시 약속, 총 이동 35분, 여유 10분이면 16시 15분 출발이다. 0시 15분 약속이라면 전날 23시 30분이 된다.
6. 일기에서 방문 표시 후 **추억 티켓**을 연다. 사진·방문지 선택이 미리보기와 일치하고, 코스 글을 별도로 켠 경우에도 일기·메모·예약 시각은 빠져야 한다.

### 이번 개선에서 추가로 확인할 경로

1. **새 여행 만들기 → 부산 → 장소 목록으로 시작**에서 첫 단계의 부산 예시와 같은 장소를 입력한다. 이전 여행의 동명 후보를 확인해 연결하고 **가까운 순으로 정리**와 2일 분할을 비교한다. 시간이 없는 장소를 숙소로 지정한 뒤 시작과 끝 위치를 확인한다. 적용 후 목록을 잠시 뺐다가 다시 열었을 때 순서와 방문 시각이 복원되어야 한다.
2. 이틀짜리 일정의 첫날에 `09:00 숙소`, `카페`, `10:10 기차`를 넣는다. **시간표 → 이동시간으로 일정 맞추기**에서 두 구간을 각 20분, 숙소와 카페 체류를 각 30분으로 설정한다. 기차 도착 예상은 10시 40분이다. 카페를 2일차로 미루고 숙소에서 기차까지 15분을 입력하면 9시 45분 도착, 25분 여유로 바뀐다. 저장과 즉시 복원을 각각 확인한다. 2일차에 옮긴 카페는 시간 미정이어야 한다.
3. 지도 **일정 공유 → 길찾기 → 복사**로 하루 일정을 복사한다. 시간표에서 시각을 변경한 뒤, 앞서 복사한 글과 새로 생성한 글이 서로 다른 시각을 표시하는지 확인한다. 메모와 방문 여부는 기본 공유 글에 포함되지 않는다.
4. 지도 **여행 모드**에서 길찾기만 열면 방문 상태는 그대로다. **다녀왔어요 · 다음 장소**로 진행하고 취소한다. 위치 거절과 허용을 따로 확인하고 이미 방문한 곳과 약속 순서가 유지되는지 본다. 원본 위치는 비교 후 버리고, 앱을 백그라운드로 보내면 도보 추정과 제안도 비운다.
5. **여행 일기 → 여행 돌아보기**에서 방문한 곳의 지도와 사진을 확인하고 **다녀온 코스 추천하기**와 **다녀온 곳으로 새 여행**을 비교한다. 개인 기록과 방문하지 않은 장소가 추천 코스에 섞이지 않아야 한다.

## 같은 예시로 홈과 동선 재현하기

프로젝트 루트에서 다음 명령을 실행한다.

```sh
dart run tool/create_demo_backup.dart
```

1. 생성된 `build/demo-trips.zip`을 테스트 기기의 파일 앱에서 열 수 있는 위치에 둔다. 압축은 그대로 둔다.
2. 홈 오른쪽 위 **⋯ → 백업 가져오기**에서 ZIP을 선택한다. 여행 6개와 사진 2장을 확인하고 한 번만 가져온다. 가져오기는 기존 여행에 추가하는 방식이므로 반복하면 중복된다.
3. 첫 티켓은 **부산 겨울 바다**다. 생성 당일에는 2일차로 열린다. 총 6개 여행, 15일차, 58개 장소, 일기 4개와 사진 2장이 들어 있다. 도쿄·제주는 예정, 파리는 날짜 미정, 런던·서울은 지난 여행이다.

생성 도구는 예시 핀과 저장소에 있는 도시 사진만 읽는다. 실제 DB나 개인 사진을 복사하지 않는다. 장소 좌표는 화면 테스트용 근삿값이다.

## 다음에 먼저 확인할 동작

| 우선순위 | 확인 경로 | 기대 결과 |
| --- | --- | --- |
| 1 | 부산 2일차 → 동선 → 개별 자물쇠 → 현재 순서와 추천 순서 비교 | 고정 위치와 방문 시각이 유지된다. 순서 적용과 되돌리기가 가능하다. |
| 2 | 부산·도쿄 → 공유 → 하루 선택 → 길찾기 | 받은 메시지의 국내 핀은 카카오맵, 해외 핀은 구글맵에서 목적지가 맞아야 한다. 실제 기기에서 장소 ID로 검색해 추가한 곳도 따로 확인한다. |
| 3 | 시간표 → 빈 시간 채우기 → 집합 공지에서 시간 조정 | 겹치거나 거꾸로 된 시간이 경고된다. 공지 수정은 시간표에 반영해 저장한 경우에만 일정에 남는다. |
| 4 | 홈 ⋯ → 추억 앨범 → 런던 또는 서울 → 일기 | 해당 일차와 대표 사진이 열린다. 일기·기분·방문 표시는 공유 문구에 들어가지 않는다. |
| 5 | 실기기에서 사진 추가 → 사진 포함 백업 → 별도 테스트 기기에서 복원 | 대표 사진과 순서가 유지된다. 사진을 제외한 기본 JSON도 계속 가져올 수 있다. |

## 사용자에게 확인할 점

국내와 해외 각 세 팀을 대상으로 테스트할 때는 일정 작성자와 수신자의 행동을 구분한다. 아래는 제안한 확인 방법이며 아직 관찰 결과는 없다.

- 작성자에게 실제 갈 곳 다섯 곳과 예약 한 곳을 주고 첫 공유까지 걸린 시간, 추천을 선택하거나 되돌린 이유, 막힌 단계를 기록한다.
- 수신자가 앱 설치 없이 메시지에서 올바른 지점의 길찾기에 도달하는지 확인한다. 이후 받은 코스를 자기 일정으로 바꾸고 다시 공유하는지 따로 본다.
- 이동 중 실제로 다시 연 화면과 여행 후 사진 티켓 또는 코스 복사를 사용했는지 묻는다. 설치 의향, 실제 재사용, 지불 의향은 별개로 기록한다.
- 기록에는 팀 번호, 소요 시간, 성공 여부와 이유 정도만 남긴다. 원문·정확한 위치·사진은 필요 없다.

## 구현 위치와 주의점

- `lib/services/course_reader.dart`는 원문에서 허용된 지도 링크와 일정만 읽는다. `lib/screens/screen_course.dart`의 수신·일괄 추가·재사용 화면에서 확인한 장소를 `lib/db/travel_repository.dart`가 한 트랜잭션으로 저장한다. 공유 핀을 구분하는 `shared_pin` 값이 있어 이 값이 포함된 백업은 이전 앱에서 복원에 실패할 수 있다.
- `lib/domain/course_plan.dart`, `lib/services/course_matcher.dart`, `lib/screens/screen_course_plan.dart`에서 여행지 주변 위치 확인, 같은 이름의 후보 선택, 숙소 왕복, 일차 분할과 제안 미리보기를 처리한다. 메신저 본문에서 지도 주소를 자동으로 열지 않는다.
- `lib/domain/trip_pace.dart`, `lib/services/travel_duration.dart`, `lib/screens/screen_trip_pace.dart`에서 구간별 이동·체류와 예약 시각을 비교한다. 국내 자동차는 국내 사용자 핀 쌍, 해외는 해당 지역 핀이나 Google 장소 ID를 지원한다. 계산한 시각은 `≈`로 구분한다. 직접 입력한 구간별 분과 이동수단, 장소별 체류와 하루 조건을 저장한다. API 응답과 자동 도보 추정치는 구간 설정에 저장하지 않는다.
- `lib/screens/screen_go.dart`, `lib/services/trip_location.dart`, `lib/domain/remaining_route.dart`에서 직접 요청한 현재 위치부터 남은 동선을 비교한다. `lib/screens/screen_story.dart`에서 다녀온 코스와 일차별 사진을 모아 본다.
- `lib/components/ui/pin_route_sketch.dart`는 모든 장소가 사용자 핀인 날에만 번호와 직선을 그린다. 지도 SDK가 연결되지 않아도 해당 핀은 누를 수 있다. 앱이 계산한 도로 경로로 설명하지 않는다.
- `lib/domain/route_advice.dart`에서 기본 고정과 추천 조건을 결정한다. `lib/domain/departure.dart`는 사용자가 직접 입력한 분 단위 시간으로 출발 시각을 계산한다.
- `lib/screens/screen_memory_pass.dart`와 `lib/services/memory_pass.dart`는 선택한 방문지로 공유용 하루를 별도로 생성하며 PNG와 글의 내용을 나누어 관리한다.
- `lib/screens/screen_map.dart`, `screen_day_route.dart`, `lib/domain/day_route.dart`에서 일차별 동선을 다룬다. 거리 기준은 직선거리다. `lib/domain/route_schedule.dart`에서 예약 여유, 마지막 도착 마감, 영업시간과 휴무를 검사한다. 미지정 구간은 직선 도보로 추정한다. 정해 둔 자동차·대중교통 구간에 소요 시간이 없으면 다른 경로로 우회해 성공한 것처럼 보여 주지 않는다.
- 시간 조건을 검사할 때 먼저 거리 기준 해를 검토한다. 추가 탐색은 전체 18곳 이하, 이동 가능한 장소 9곳 이하에서 최대 32,000개 탐색 노드로 제한한다. 더 큰 일정은 제한된 후보를 비교한다. 기존 순서가 시간 조건에 맞지 않을 때는 조건을 만족하는 더 먼 대안도 허용한다.
- `lib/components/ui/bot_sheet_share_preview.dart`, `lib/services/service_share.dart`, `service_navigation.dart`에서 미리보기와 지도 링크를 만든다. 공급자 정보 저장 범위는 [장소 저장 문서](place-storage/README.md)를 따른다.
- `lib/domain/day_focus.dart`와 `lib/components/ui/day_stop_card.dart`에서 지도에 표시할 장소와 다음 시각을 결정한다. 일차별 선택은 앱을 종료할 때까지 기억하고, 방문 여부를 자동 변경하지 않는다.
- `lib/db/app_database.dart`의 v8은 `trip.journal`, `trip.mood`, `trip.coverPhotoId`, `place.visited`, `place.routeLocked`를 추가했다. v9는 예약 시각을 고정하는 `place.timeLocked`를 추가한다. 동선 순서 고정과 독립적으로 저장하며, 이전 백업의 기본값은 고정 해제다. 일정과 고정 설정의 저장 및 복원은 `lib/db/travel_repository.dart`에서 처리한다.
- v11은 `place.timeEstimated`로 예상 시각과 직접 정한 시각을 구분한다. v12에서는 이전 개발 버전의 불필요한 테이블과 트리거만 정리한다. 일정, 사진, 일기와 방문 표시가 유지되는지 새 설치와 기존 버전에서 확인한다.
- `lib/services/photo_backup.dart`에서 ZIP 백업을 검사한다. 개인 기록을 포함하는 백업은 암호화되지 않는다. 테스트할 때는 예시 데이터만 사용한다.

### v13 저장 범위

| 보관 대상 | 위치 | 백업 |
| --- | --- | --- |
| 일차별 출발·마감, 예약 여유, 체류·영업시간, 방향별 이동 입력값 | `plan_day`, `plan_stop`, `plan_leg` | JSON과 ZIP의 일차별 `plan`에 보관한다. 복원할 때 일차 내 번호를 새 장소 ID로 변환한다. |
| 여행 초안, 여행별 장소 후보 | `planning_draft` | 현재 기기에만 남는다. 여행 생성과 잠시 빼둔 목록 이관은 하나의 트랜잭션이다. |
| 사진에 연결한 장소 | `photo_label` | 사진을 포함한 ZIP의 `photoPlaces`에서 복원한다. 일반 일정 공유에는 포함하지 않는다. |

외래키와 삭제 시 연쇄 정리를 사용한다. 저장할 때 현재 일차와 편집을 시작했을 때의 장소, 순서, 시간, 설정을 비교한다. 일부 조건만 저장할 때는 재계산이 필요한 미방문 예상 시각을 비운다. 옛 백업에서 새 필드가 없으면 기본값을 쓴다. 사진 연결은 기존 `photo.place_id` 값과 독립적이다.

## 검증 범위

2026년 12월 16일에 Flutter 3.44.9, Dart 3.12.2, JDK 17, Xcode 27.2 환경에서 확인했다.

- `flutter analyze --no-pub` 지적 없음. 새 설치, 기존 개발 DB 이전, 메시지 미리보기와 일정·길찾기 공유를 포함한 `flutter test --no-pub` 600개가 통과했다. 한국어·영어 320×568 화면에서 글씨를 1.6배로 키운 뒤 지도 없이 장소 목록으로 시작하는 경로도 검사했다.
- 원본 프로젝트의 로컬 설정은 그대로 두고 별도 빌드 폴더에서 빈 예시 키로 Android 디버그 APK와 iOS 시뮬레이터 앱을 빌드했다. APK v2 서명을 검증했다. iPhone 17 Pro iOS 26.2 시뮬레이터에서 v12 → v13 업그레이드 후 SQLite 무결성 검사와 티켓형 홈을 확인했다. 최종 빌드를 덮어 설치한 뒤에도 기존 여행 6개, 일차 15개, 장소 58곳, 사진 2장, 일기 4개가 유지되는 것을 확인했다.
- Claude Fable 5.2의 두 차례 코드 검토 후 도착 지연, 이른 예약과 숙소, 구간 설정 보존, 후보 유실과 중복 예방을 보완했다. 실행 검증은 별도로 진행했다.
- 개발 화면 모음은 로컬 `build/trip-improvements-20261216/index.html`에 있다. 화면 너비 320, 390, 1,280픽셀에서 9개 항목 전환과 이미지 18개 표시를 확인했다. 같은 폴더에 `trip-scheduler-debug.apk`를 두었다. 두 결과물은 로컬 빌드 폴더에만 있다.
- 모의 OS 공유 채널에서 현재 장과 4장 전체의 PNG 파일 형식과 텍스트를 검사했다. 링크를 켠 경우에만 선택한 카카오맵 링크 1개가 붙고 페이지를 바꾼 뒤에는 제외됐다. 외부 메신저로는 전송하지 않았다.
- 실제 지도 키를 쓰는 API 호출은 하지 않았다. 외부 길찾기 앱의 실제 목적지, 실기기 GPS·사진 권한, 메신저의 지도 링크 전달은 추가 확인 대상이다. Android Gradle·Kotlin 지원 예정 변경과 iOS UIScene·Google Maps 플러그인 Swift Package Manager 경고가 있다. [출시 전 점검표](../README.md)도 함께 확인한다.

## 이번 개선의 변경 파일

작업 시작 때 이미 있던 변경은 목록에서 제외했다. 문서는 `README.md`와 `docs/HANDOFF.md`를 갱신했다. `lib/l10n/gen/`은 한국어·영어 ARB에서 다시 생성한다.

### 추가한 파일

- `lib/components/ui/`  `plan_fields.dart`, `travel_start.dart`, `trip_drafts.dart`
- `lib/db/`  `plan_store.dart`, `planning_store.dart`
- `lib/domain/`  `day_plan.dart`, `route_schedule.dart`, `trip_recap.dart`
- `lib/screens/`  `review_delay.dart`, `screen_wishlist.dart`
- `test/`  `planning_store_test.dart`, `route_schedule_test.dart`

### 수정한 파일

- `lib/`  `main.dart`
- `lib/components/map/`  `trip_map.dart`
- `lib/components/ui/`  `bot_sheet_meeting.dart`, `bot_sheet_save_place.dart`, `bot_sheet_share_preview.dart`, `day_time_receipt.dart`, `itinerary_cards.dart`, `map_top_bar.dart`
- `lib/db/`  `app_database.dart`, `photo_repository.dart`, `travel_repository.dart`
- `lib/db/model/`  `model_photo.dart`, `model_trip.dart`
- `lib/domain/`  `course_plan.dart`, `day_route.dart`, `day_timing.dart`, `remaining_route.dart`, `route_advice.dart`, `travel_course.dart`, `trip_pace.dart`
- `lib/l10n/`  `app_en.arb`, `app_ko.arb`
- `lib/l10n/gen/`  `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_ko.dart`
- `lib/screens/`  `screen_course.dart`, `screen_course_plan.dart`, `screen_day_route.dart`, `screen_day_timing.dart`, `screen_go.dart`, `screen_journal_album.dart`, `screen_map.dart`, `screen_photo_viewer.dart`, `screen_search.dart`, `screen_story.dart`, `screen_travel.dart`, `screen_trip_pace.dart`, `travel_list_card.dart`
- `lib/services/`  `course_reader.dart`, `photo_backup.dart`, `service_share.dart`
- `lib/store/`  `journal_memories.dart`, `pods_photo.dart`
- `lib/store/current_travel/`  `pods_current_travel.dart`
- `test/`  `course_plan_test.dart`, `go_mode_test.dart`, `itinerary_cards_test.dart`, `itinerary_story_test.dart`, `journal_album_test.dart`, `journal_memories_test.dart`, `new_trip_flow_test.dart`, `pace_persistence_test.dart`, `photo_backup_test.dart`, `photo_repository_test.dart`, `screen_day_route_test.dart`, `share_directions_test.dart`
