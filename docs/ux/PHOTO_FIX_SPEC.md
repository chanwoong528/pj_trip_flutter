# 사진 기능 수정 지시서 (2차)

1차 구현: `docs/ux/PHOTO_SPEC.md`. 리뷰 원문: `$TMPDIR/review-pj_trip_flutter.md`(아래에 요약함).

## A. 버그 (리뷰, 심각도순) — 모두 고친다
1. **[높음] 배너 [버리기]가 사진첩 저장 실패·대기 원본을 지운다** (screen_photos.dart 배너, photo_repository.dart discard)
   - 버리기는 gallery_state가 saved/notNeeded인 초안만 대상으로 한다.
   - 저장 실패·대기 원본은 "다시 시도"만 할 수 있다. 정말 지우려면 "사진첩에 없는 원본 N장이 영구히 삭제돼요"라는 별도 확인을 거친다.
2. **[중간] 일차·여행 삭제 때 사진첩 미저장 원본도 지운다** (travel_repository.dart)
   - 삭제 확인 문구에 "사진첩에 저장되지 않은 사진 N장도 함께 삭제돼요"를 덧붙인다. N>0일 때만.
   - 또는 삭제 전에 사진첩 저장을 한 번 시도한다. 둘 중 간단한 쪽을 택하고 이유를 보고한다.
3. **[중간] Android 압축 OOM**: 원본 크기로 `inSampleSize`(2의 거듭제곱, 긴 변이 1600 이상 남는 최대값)를 계산해 `compressAndGetFile`에 넘긴다.
4. **[중간] `ResolutionPreset.high`는 720p다**: 사진첩에 남는 원본이 720p가 된다. `ResolutionPreset.max`로 바꾼다.
5. **[중간] 카메라 stage가 실패하면 사진이 어디에도 남지 않는다**
   - 사진첩 저장을 stage보다 먼저 하거나, stage가 실패해도 `takePicture` 캐시 파일로 사진첩 저장을 시도한다.
   - 장소 상세 시트의 오래된 travel 스냅샷: 일차를 최신 상태로 다시 찾는다. `firstWhere`에는 orElse 처리를 한다(못 찾으면 버튼을 숨긴다).
6. **[낮음] photo_picker 잔여 행**: insert는 `ConflictAlgorithm.replace`로 한다. recover는 실패해도 finally에서 정리한다.
7. **[낮음] 카메라 lifecycle 체인에 catchError가 없다**: 오류가 나도 체인이 계속되게 한다. 오류는 `logErrorSafely`로 남긴다.
8. **[낮음] 셔터 중 inactive**: takePicture가 끝날 때까지 dispose를 미룬다.
9. **[낮음] ImageDescriptor로 디코드하지 못하는 형식**: 실패하면 크기 계산 없이 `flutter_image_compress`의 minWidth/minHeight 방식으로 대체한다. 그래도 실패하면 그 장만 건너뛴다.

## B. 시뮬레이터에서 발견 — 고친다
10. **일차 사진 줄의 썸네일을 탭해도 보기 화면이 열리지 않는다.** 원인을 찾아 고친다.
    - 일차 패널이 DraggableScrollableSheet 안에 있어 제스처가 경쟁하거나, `context`가 잘못됐거나, ListView 안 InkWell에 Material 조상이 없는 문제 등을 의심한다.
    - 위젯 테스트로 "썸네일 탭 → ScreenPhotoViewer 열림"을 고정한다.
11. **사진 줄 레이아웃**:
    - 화면 좌우 여백 `AppSpacing.screen`을 준다. 지금은 x=0에 붙어 있다.
    - 썸네일에 `AppRadius.chip` 둥근 모서리를 준다.
    - 줄 위에 작은 라벨을 단다(모노 스타일, 예: "PHOTOS · 2"). 기존 `AppTextStyles.monoLabel` 같은 토큰을 쓴다.
    - 썸네일 크기는 72pt 정도로 한다. 상수로 둔다.
    - "+N" 칸도 같은 크기·모서리로 맞춘다.

## C. 코드 품질 — 사용자 전역 규칙(`~/.claude/CLAUDE.md`)에 맞춘다
12. 한 글자 변수(`l`, `s`, `r`, `i`, `p` 등)를 의미 있는 이름으로 바꾼다. 예: `l10n`, `snapshot`, `photo`, `index`. 이벤트 핸들러는 `on` 접두사를 쓴다.
13. **build 안에서 Future를 새로 만들어 FutureBuilder에 넘기지 않는다.**
    - 지금은 리빌드마다 DB 조회가 다시 돌고 화면이 깜빡일 수 있다.
    - 기존 앱처럼 Riverpod provider를 쓴다(일차별 사진 목록·초안·미저장 원본). `photo_repository`를 provider로 노출하고, 변경 뒤에는 invalidate한다.
    - `@riverpod` 생성 코드를 쓰면 `dart run build_runner build --delete-conflicting-outputs`를 직접 실행한다.
14. DB 행을 `Map`으로 화면까지 넘기지 않는다. `ModelPhoto`, `ModelPhotoDraft` 같은 불변 모델(`lib/db/model/` 스타일)로 바꾼다.
15. 매직 넘버를 상수로 뺀다. 긴 위젯은 의미 단위로 나눈다. `screen_photos.dart`가 너무 크면 `lib/components/ui/photo/` 아래로 분리한다.
16. `if (mounted) showAppSnackBar(...)`처럼 중괄호 없는 if 경고가 있으면 정리한다.

## 제약
- 동작과 지시서 1차 범위는 바꾸지 않는다(새 기능 추가 금지). 새 패키지도 추가하지 않는다.
- `flutter analyze`(경고 0)와 `flutter test`가 모두 통과해야 한다. 기존 125개 테스트를 유지하고, A·B 항목마다 가능한 범위에서 테스트를 추가한다.
- 오래 걸리는 명령은 그냥 실행해도 된다. 시뮬레이터 앱은 건드리지 않는다(Claude가 확인한다).
- 커밋 금지. 이 저장소 밖 수정 금지. 에이전트 추가 생성 금지.

## 끝나면
`hc send` 로 보고한다.
- 바꾼 파일
- 항목별 처리 결과
- 2번에서 택한 방식과 이유
- 10번의 원인
- analyze·test 결과(테스트 개수)
