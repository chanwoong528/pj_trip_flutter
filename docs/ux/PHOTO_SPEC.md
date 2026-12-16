# 일차 사진 기능 구현 지시서 (Codex)

근거: `docs/product/PHOTO_DEBATE.md`의 3·4라운드 합의(Codex 턴 4 결론이 최종이다). 이 문서와 토론이 다르면 이 문서를 따른다.

## 목표
일차 화면에서 사진을 찍거나 가져와서 그 일차에 붙인다. 일차 사진은 한 장씩 보거나 제거할 수 있고, 공유할 때는 여러 장을 고를 수 있다.

## 이미 준비된 것 (Claude가 했다)
- `pubspec.yaml`에 `image_picker ^1.2.4`, `camera ^0.12.2`, `flutter_image_compress ^2.5.1`, `gal ^3.0.1`이 추가돼 있고, `flutter pub get`도 끝났다. 다른 패키지는 추가하지 마라.
- 너는 flutter·dart 명령을 실행할 수 없다고 가정한다. Claude가 `flutter gen-l10n`, `dart run build_runner build`, `flutter analyze`, `flutter test`를 대신 돌린다.
  - `@riverpod` 생성 코드(`*.g.dart`)가 필요하면 소스만 쓰고, 보고서에 "build_runner 필요"라고 적어라.
  - arb에 문자열을 추가하면 `lib/l10n/gen/`은 건드리지 마라. Claude가 생성한다.

## 사용자 흐름 (최종)

### 1. 진입
- 일차 화면(`lib/screens/screen_map.dart`의 일차 목록, `lib/components/ui/list/list_places.dart`)에 **[사진 넣기]** 버튼 하나를 둔다.
- 누르면 작은 바텀시트에 **찍기 / 가져오기** 두 가지를 보여 준다. 기존 `BotSheetFrame`을 쓴다.
- 장소 상세 시트(`bot_sheet_place_detail.dart`)에도 [사진 넣기]를 둔다. 이 경로로 들어오면 그 장소가 기본으로 지정된다.

### 2. 찍기 (앱 안 카메라, 여러 장)
- 새 화면 `ScreenPhotoCamera`. `camera` 플러그인의 `CameraController`를 쓰고, `enableAudio: false`로 둔다.
- 화면 구성:
  - 미리보기
  - 셔터
  - 아래쪽 방금 찍은 썸네일 줄과 장수
  - [완료]
  - 닫기
- 첫 셔터 전에 한 번만 안내한다: "찍은 사진은 모두 사진첩에 저장해요. 다음 화면에서 일정에 넣을 사진을 골라요". 본 적이 있으면 다시 띄우지 않는다. 저장은 sqflite 등 기존 방식을 쓰고 새 패키지는 추가하지 않는다.
- 셔터를 누를 때마다:
  1. `takePicture()` 결과를 고유 ID 파일명으로 **앱 문서 폴더 아래 `photos/pending/`**에 옮긴다. 캐시 폴더에 두지 않는다.
  2. 초안(draft) 레코드를 DB에 기록한다.
  3. 원본을 `gal`로 사진첩에 저장한다. 앨범은 만들지 않는다.
     - iOS 권한은 추가 전용이다. `Gal.requestAccess(toAlbum: false)`, `NSPhotoLibraryAddUsageDescription`.
     - 저장 상태(대기·완료·실패)를 기록한다.
  4. 파일을 확보하기 전까지 셔터와 완료를 막는다. 성공한 장수만 올린다.
- 앱 생명주기: inactive가 되면 컨트롤러를 해제하고, resumed가 됐을 때 이 화면이 아직 떠 있으면 다시 초기화한다.
- 카메라 권한을 거부하면 안내 문구와 함께 [가져오기]로 바꿔 갈 수 있게 한다.
- [완료]를 누르면 3번 선택 목록으로 간다. 0장이면 그냥 닫는다.

### 3. 선택 목록 (찍기 다음에만)
- 새 화면 `ScreenPhotoReview`. 찍은 사진을 격자로 보여 주고, **처음에는 모두 선택**된 상태다. 탭하면 선택이 토글된다.
- 각 사진에 장소 칩(선택)을 둔다. 누르면 같은 일차의 장소 목록에서 고른다. 기본값은 "장소 없음"이고, 장소에서 들어왔으면 그 장소다.
- [더 가져오기]: 시스템 피커로 고른 사진을 이 목록에 추가한다(선택된 상태로).
- 하단 [N일차에 K장 넣기] 버튼을 누르면 선택된 것만 확정 사진으로 만든다.
- 뒤로 가기를 해도 선택과 장소 지정은 초안에 남는다.

### 4. 가져오기 (확인 목록 없이 바로)
- `ImagePicker().pickMultiImage(requestFullMetadata: false)`를 쓴다. 전체 사진 읽기 권한은 요청하지 않는다.
- 피커를 열기 전에 시트에 대상 일차를 표시한다: "1일차 · 6월 12일". 날짜가 없으면 "1일차"만.
- Android에서 피커를 열기 전에 대상 일차·장소를 초안에 기록해 둔다. 앱이 다시 시작되면 `retrieveLostData()` 결과를 원래 일차에 붙인다.
- 고르고 나면 바로 확정 사진으로 만든다. 가져온 원본은 사진첩에 다시 저장하지 않는다.
- 끝나면 스낵바로 알린다: "N장을 1일차에 넣었어요". 일부가 실패하면 "8장 중 5장 넣었어요".

### 5. 확정 사진 만들기 (공통)
- `flutter_image_compress`로 **긴 변 최대 1600px** JPEG(품질 85) 사본을 만든다. 작은 사진은 키우지 않는다. EXIF 방향은 반영하되 두 번 회전하지 않는다.
- 사본은 앱 문서 폴더의 `photos/<photoId>.jpg`에 둔다. DB에는 **상대 경로**만 저장한다. 절대 경로는 iOS 재설치·업데이트 때 바뀐다.
- 한 장씩 처리한다. 메모리 문제로 여러 장을 동시에 풀어 놓지 않는다.
- 확정 사진에도 초안과 같은 사진 ID를 써서, 재시도할 때 중복되지 않게 한다.

### 6. 보기
- 일차 화면: 그 일차에 사진이 있으면 **장소 목록 아래**에 작은 가로 사진 줄을 둔다. 장소 목록 위에 크게 두지 않는다.
  - 정렬: 장소 순서 → 장소 안에서는 추가 순서 → 장소 없는 사진은 맨 뒤에 추가 순서대로.
  - 사진이 없으면 줄을 그리지 않는다.
- 장소 카드(목록 행)와 장소 상세: 그 장소 사진 썸네일 최대 3장과 "+N".
- 썸네일을 탭하면 `ScreenPhotoViewer`가 열린다. 좌우로 넘기며 보고, 다음 동작을 할 수 있다.
  - [공유]: 기존 `share_plus`로 사본 파일을 공유한다.
  - [장소 지정/변경]
  - [일차에서 제거]: 확인 문구 "일차에서 제거할까요? 사진첩 원본은 남아요". 앱 사본 파일도 지운다.
- 썸네일은 `Image.file`에 `cacheWidth`를 줘서 작게 디코딩한다.

### 6.1. 일차별 사진 공유
- 지도와 여행 일기의 **PHOTOS** 옆에 확정 사진이 있을 때만 **공유**를 표시한다.
- 해당 일차의 사진이 모두 선택된 상태로 열린다. 사진을 눌러 선택을 바꾸거나 전체 선택·해제를 할 수 있다. 선택이 0장이면 공유 버튼을 비활성화한다.
- **사진 N장 공유하기**를 누르면 표시 순서대로 선택한 JPEG 사본만 시스템 공유창에 넘긴다. 선택한 사진이 사라지면 해당 위치를 알려 주고 공유를 중단한다.
- 시스템 공유창을 취소하면 선택이 유지된다. 선택 화면을 나갔다 다시 열면 모두 선택된다. 선택 상태는 사진·초안에 저장하지 않는다.

### 7. 복구 배너
- 일차 화면을 열었을 때 그 일차에 확정되지 않은 촬영 초안이 있으면 배너를 띄운다: "사진 N장 이어서 고르기". 탭하면 선택 목록(3번)이 열린다. 배너에 [닫기(버리기)]도 둔다. 버리면 앱 파일만 지운다. 사진첩 원본은 남는다.
- 사진첩 저장에 실패한 원본이 있으면 같은 배너에 "사진첩 저장 실패 N장 · 다시 시도"를 함께 보여 준다. 재시도에 성공하면 pending 원본 파일을 지운다.

### 8. 용량 표시
- 홈 화면 "…" 메뉴의 데이터 화면(`screen_data_sources.dart`가 맞지 않으면 메뉴에 한 줄 추가)에 "앱에 저장된 사진 N장 · 32MB"를 보여 준다. 확정 사본과 pending 파일을 모두 포함한다.

## 데이터 (DB 스키마 v4, `lib/db/app_database.dart` 규칙대로 `_migrateToV4` 추가)
```
photo(
  id TEXT PRIMARY KEY,            -- 고유 ID (UUID 등, 패키지 추가 없이 Random으로 생성)
  trip_id INTEGER NOT NULL REFERENCES trip(id) ON DELETE CASCADE,
  place_id INTEGER NULL REFERENCES place(id) ON DELETE SET NULL,
  file_path TEXT NOT NULL,        -- 앱 문서 폴더 기준 상대 경로
  sort_order INTEGER NOT NULL,
  created_at TEXT NOT NULL
)
photo_draft(
  id TEXT PRIMARY KEY,
  trip_id INTEGER NOT NULL REFERENCES trip(id) ON DELETE CASCADE,
  place_id INTEGER NULL REFERENCES place(id) ON DELETE SET NULL,
  source TEXT NOT NULL,           -- 'camera' | 'picker'
  file_path TEXT NOT NULL,        -- pending 원본 상대 경로
  is_selected INTEGER NOT NULL DEFAULT 1,
  gallery_state TEXT NOT NULL,    -- 'pending' | 'saved' | 'failed' | 'notNeeded'
  sort_order INTEGER NOT NULL,
  created_at TEXT NOT NULL
)
```
- 장소를 지정할 때는 그 장소의 `trip_id`가 사진의 `trip_id`와 같은지 검증한다. 장소를 다른 일차로 옮기면, 그 장소에 붙은 사진의 `trip_id`도 같이 옮긴다.
- 장소를 삭제하면 연결만 풀린다(SET NULL). 사진은 일차 사진으로 남는다. 일차·여행을 삭제하면 DB 행은 CASCADE로 지워지고, **앱 파일도 지운다**. 저장소 메서드에서 지울 파일 경로를 먼저 읽고 커밋한 뒤 파일을 지운다.
- 외래 키가 실제로 켜져 있는지(`PRAGMA foreign_keys`) 확인한다. 꺼져 있으면 CASCADE 대신 저장소 코드에서 직접 지운다.
- 저장소: 기존 `TravelRepository`에 메서드를 추가하거나 `PhotoRepository`를 새로 만든다. 파일 입출력은 테스트할 수 있게 디렉터리를 주입받는다.
- **백업 JSON(`service_backup.dart`)에는 사진·초안을 넣지 않는다.** 기존 백업 테스트가 깨지지 않아야 한다.

## 권한과 플랫폼 설정
- iOS `ios/Runner/Info.plist`:
  - `NSCameraUsageDescription`: "여행 일차에 넣을 사진을 찍을 때 카메라를 사용해요."
  - `NSPhotoLibraryAddUsageDescription`: "앱에서 찍은 사진 원본을 사진첩에 저장해요."
  - `NSPhotoLibraryUsageDescription`: "사진첩에서 고른 사진을 여행 일차에 넣어요." (플러그인 요구. 전체 접근은 요청하지 않는다)
  - `NSMicrophoneUsageDescription`은 넣지 않는다(enableAudio: false).
- Android `AndroidManifest.xml`:
  - `CAMERA` 권한.
  - 사진첩 저장용 `WRITE_EXTERNAL_STORAGE`에 `android:maxSdkVersion="28"`을 붙인다.
  - 전체 읽기 권한(`READ_MEDIA_IMAGES` 등)은 넣지 않는다.
  - `gal`·`image_picker` 문서가 요구하는 설정이 있으면 따른다.

## UI 규칙
- 기존 디자인 토큰(`AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius`)과 컴포넌트(`PrimaryButton`, `WeakButton`, `BotSheetFrame`, `showAppSnackBar`)를 쓴다. 보딩패스 톤을 유지한다.
- 모든 문자열은 `lib/l10n/app_ko.arb`와 `app_en.arb`에 추가한다. 한국어는 "~해요"체를 쓴다.
- 접근성: 버튼과 썸네일에 의미 있는 `Semantics`/`tooltip`을 단다. 썸네일 라벨 예: "1일차 사진 3/12".
- 매직 넘버는 이름 있는 상수로 둔다(1600, 85, 썸네일 크기 등).

## 테스트 (Claude가 실행한다)
- DB 마이그레이션 v3→v4. 기존 데이터가 보존되고 새 테이블이 생기는지.
- 저장소:
  - 확정 사진 추가·정렬
  - 장소 지정 검증(다른 일차의 장소는 거부)
  - 장소 삭제 시 SET NULL, 일차 삭제 시 행과 파일 삭제
  - 장소를 다른 일차로 옮기면 사진도 따라감
  - 같은 ID 재시도 시 중복 없음
- 백업 JSON에 사진이 들어가지 않는지(기존 테스트 확장).
- 위젯 테스트(가능한 범위):
  - 선택 목록이 처음에 모두 선택돼 있고, 해제한 사진은 넣지 않는지
  - 사진이 없으면 일차 사진 줄을 그리지 않는지
- 카메라·피커·gal 플랫폼 호출은 인터페이스로 감싸서 테스트에서 가짜로 바꿀 수 있게 한다.

## 하지 말 것
- 갤러리 자산 ID 저장, 여행 앨범 생성, 전체 사진 읽기 권한, 날짜·위치 자동 수집
- 사진 포함 백업, 일정표 이미지에 사진 넣기, 일정 글과 사진 동시 전송
- 장소당 장수 제한
- 커밋, 새 패키지 추가, 기존 기능 동작 변경

## 끝나면
`${TMPDIR}/codex-report-pj_trip_flutter.md`에 보고한다.
- 바꾼 파일 목록
- Claude가 돌려야 할 명령(gen-l10n, build_runner 여부)
- 확신이 없는 부분(플러그인 API 시그니처 등)
- 실기기에서 확인해야 할 항목
