# Trip Scheduler (pj_trip)

지도 위에서 일차별 여행 일정을 짜는 Flutter 앱. 한국은 카카오 지도 + 카카오 로컬 검색, 해외는 구글 지도 + Google Places를 쓴다. 데이터는 기기 안 SQLite에만 저장된다.

## 실행

```sh
cp .env.example .env        # 키를 채운다
flutter pub get
flutter run --dart-define-from-file=.env
```

- 키는 `--dart-define-from-file`로 빌드 시 주입한다. `.env`를 앱 에셋으로 번들하지 않는다.
- Android의 Google Maps 키(`GOOGLE_MAPS_API_KEY_AOS`)는 Gradle이 `.env`에서 읽어 매니페스트에 넣는다.
- `APP_SHARE_URL`에 공개된 앱 소개 페이지나 스토어의 HTTPS 주소를 지정하면 공유 미리보기에 ‘앱 링크 포함’ 옵션이 생긴다. 비워 두면 옵션을 숨긴다. 링크는 보낼 때 직접 선택해야 들어간다.
- VS Code 실행 구성(`.vscode/launch.json`)에는 위 옵션이 이미 들어 있다.

## 코드 생성

```sh
dart run build_runner build -d   # Riverpod (*.g.dart)
flutter gen-l10n                 # lib/l10n/*.arb -> lib/l10n/gen
```

## 테스트

```sh
flutter analyze
flutter test
```

## 구조

```
lib/
├── config/      빌드 시 주입되는 키
├── db/          AppDatabase(스키마 버전·마이그레이션), TravelRepository, 모델
├── domain/      PlaceCandidate(검색 결과), GeoBounds, 지도 뷰 모델
├── services/    검색 / 길찾기 / 공유 / 백업
├── store/       Riverpod 프로바이더
├── components/  지도(카카오·구글)와 UI 조각
├── screens/     홈 / 여행 만들기 / 지도 / 장소 검색
└── utils/       한국 판별, 카메라 계산, 날짜·라벨
```

- 화면은 DB를 직접 만지지 않고 `TravelRepository`(→ `currentTravelProvider`)만 쓴다.
- 제공자별 좌표 변환은 `PlaceCandidate`의 팩토리에서만 한다.

## DB 스키마 변경

`lib/db/app_database.dart`의 주석 참고: `schemaVersion`을 올리고 `_migrateToV{N}`을 추가한다. 이미 배포된 마이그레이션은 수정하지 않는다.

## 릴리스 (Android)

1. 업로드 키스토어를 만든다 (`android/key.properties.example` 참고).
2. `android/key.properties`를 만든다. 없으면 릴리스 빌드가 디버그 키로 서명되어 스토어에 올릴 수 없다.
3. `flutter build appbundle --dart-define-from-file=.env`

## 출시 전 확인

- [ ] 각 API 키에 앱 제한(패키지명+SHA-1 / 번들 ID)과 일일 쿼터 설정. Kakao REST 키·Google Places 키는 앱 바이너리에 포함되므로, 트래픽이 생기면 서버 프록시로 옮긴다.
- [x] Google Places 결과(이름·주소·좌표)의 기기 저장이 약관상 허용 범위인지 확인. 장소 ID·사용자 입력만 저장하고, 구글 좌표는 별도 캐시에 29일만 둔다(`docs/place-storage/README.md`).
- [ ] 개인정보처리방침 URL, 스토어 등록 정보, 앱 아이콘.
- [ ] Kakao Developers에 플랫폼 등록: Android 패키지명 + 키 해시(디버그·릴리스 각각, `KakaoMapSdk.instance.hashKey()`로 확인), iOS 번들 ID.
- [ ] 카카오 지도는 Android x86/x64를 지원하지 않는다(Intel 에뮬레이터 불가, 실기기나 arm64 에뮬레이터 사용).
- [ ] 최소 지원 버전인 iOS 15의 실기기에서 지도 열기, 촬영 및 사진 가져오기, 일정 공유 확인.
