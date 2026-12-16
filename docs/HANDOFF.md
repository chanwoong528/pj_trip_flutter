# 여행 일정 앱 개발 인수인계

2026년 12월 15일 기준 작업 브랜치는 `release-prep`이다. 홈은 `My Trips` 티켓을 눌러 일정 지도를 여는 구조를 유지한다. 다음 작업의 우선순위는 **하루 동선 짜기 → 일행에게 일정 보내기 → 받은 링크로 길찾기**다. 여행 일기와 추억 앨범은 사진을 보며 선택해서 여는 기능이다.

## 회사 컴퓨터에서 시작하기

기존 저장소에서 아래 명령으로 최신 브랜치를 받는다. 로컬 작업이 있으면 먼저 보존한다.

```sh
git status --short --branch
git fetch origin
git switch release-prep
git pull --ff-only origin release-prep
flutter --version
flutter pub get
test -f .env || cp .env.example .env
flutter devices
flutter run --debug --dart-define-from-file=.env
```

- 검증 환경은 Flutter 3.44.9, Dart 3.12.2, Android 빌드용 JDK 17, Xcode 27.2다. 여러 기기가 보이면 마지막 명령에 `-d <기기 ID>`를 추가한다.
- 지도와 검색을 확인하려면 실행 전에 로컬 `.env`에 예시 파일의 카카오·구글 키를 채운다. Android는 빌드 시 파일 자체도 필요하다. `APP_SHARE_URL`은 선택 사항이다. 키와 서명 파일은 Git에 넣지 않는다.
- 오늘 확인한 iPhone 17 Pro는 iOS 26.2 시뮬레이터다. 홈에서 여행이 0건이면 빈 티켓이 뜬다. 기기별 SQLite에 저장하므로 Git으로 코드를 받아도 다른 기기의 일정은 나타나지 않는다.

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

## 구현 위치와 주의점

- `lib/screens/screen_map.dart`, `screen_day_route.dart`, `lib/domain/day_route.dart`에서 일차별 동선을 다룬다. 추천 기준은 직선거리다. 이동 시간과 교통 정보는 반영하지 않는다. 위치가 없는 곳과 그 앞뒤는 고정하고 확인된 구간만 비교한다.
- `lib/components/ui/bot_sheet_share_preview.dart`, `lib/services/service_share.dart`, `service_navigation.dart`에서 미리보기와 지도 링크를 만든다. 공급자 정보 저장 범위는 [장소 저장 문서](place-storage/README.md)를 따른다.
- `lib/domain/day_focus.dart`와 `lib/components/ui/day_stop_card.dart`에서 지도에 표시할 장소와 다음 시각을 결정한다. 일차별 선택은 앱을 종료할 때까지 기억하고, 방문 여부를 자동 변경하지 않는다.
- `lib/db/app_database.dart`의 v8은 `trip.journal`, `trip.mood`, `trip.coverPhotoId`, `place.visited`, `place.routeLocked`를 추가했다. v9는 예약 시각을 고정하는 `place.timeLocked`를 추가한다. 동선 순서 고정과 독립적으로 저장하며, 이전 백업의 기본값은 고정 해제다. 일정과 고정 설정의 저장 및 복원은 `lib/db/travel_repository.dart`에서 처리한다.
- `lib/services/photo_backup.dart`에서 ZIP 백업을 검사한다. 개인 기록을 포함하는 백업은 암호화되지 않는다. 테스트할 때는 예시 데이터만 사용한다.

## 검증 범위

`flutter analyze`, `flutter test`, Android 디버그 APK, iOS 시뮬레이터 디버그 빌드를 확인했다. 실제 지도 키가 없는 환경에서 빌드했으므로 **실기기의 지도 렌더링·검색, 메신저 수신 후 앱 연결, 사진 권한과 파일 선택**은 추가 확인이 필요하다. 빌드 시 Android Gradle·Kotlin 지원 종료 예정 경고와 iOS UIScene·Google Maps 플러그인의 Swift Package Manager 관련 경고가 있다. [실행·출시 전 점검표](../README.md)도 참고한다.
