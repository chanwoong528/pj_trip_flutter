# pj_trip_flutter 장소 저장 최종 설계 (2026-12-10)

전제(constraint.md): 국내 검색은 카카오, 해외 검색은 구글을 그대로 쓴다. 문제는 저장 방식과 아키텍처를 바꿔서 해결한다.
참고한 보고서: claude-report.md, claude-crossreview.md, codex-report-pj_trip_flutter.md, biz-license.md, biz-opendata.md.

근거 표기:
- **[약관]** 약관 원문
- **[포럼]** 카카오 DevTalk 담당자 답변(구속력 없음)
- **[추정]** 내 판단
- **[확인필요]** 서면 문의(8절)로 확정할 항목

이 문서는 법률 자문이 아니다.

---

## 0. 한 장 요약

| | 저장한다 (기기 SQLite, 백업) | 저장하지 않는다 (메모리에만 둔다) | 다시 표시하는 방법 |
|---|---|---|---|
| **국내(카카오)** | 카카오 장소 ID, **사용자가 친 검색어**, 사용자 라벨, 메모, 시각. 사용자가 지도에서 직접 찍은 핀 좌표(카카오 응답이 아닌 값) [확인필요] | 카카오 응답의 상호, 주소, 좌표, 카테고리 | 화면에 띄울 때 저장한 검색어로 키워드 검색을 다시 호출해 같은 ID를 찾는다. 결과는 세션 메모리 캐시에 둔다 |
| **해외(구글)** | place_id, 사용자 라벨, 메모, 시각, 사용자 핀 좌표 | displayName, formattedAddress | 화면에 띄울 때 Place Details를 호출한다. 결과는 세션 메모리 캐시에 둔다 |
| **해외 좌표** | **별도 캐시 파일**에 최대 29일(약관 30일에서 하루 여유). OS 백업에서 제외 | - | 만료되면 다음 표시 때 Details(location만)로 갱신한다 |
| **여행지(Nominatim)** | 이름, 좌표, 범위(ODbL. 개별 지오코딩 결과는 저장 가능) | - | - |

오프라인에서 보이는 것:
- **해외**: 라벨, 메모, 시각, 번호 마커, 경로. 마지막으로 온라인에서 연 뒤 29일까지만이다.
- **국내**: 라벨, 메모, 시각은 보인다. 마커와 경로는 사용자 핀이 있는 장소만 그려진다.
- 상호와 주소는 국내든 해외든 오프라인에서 보이지 않는다. 이것이 이 설계의 정직한 한계다(6절).

---

## 1. 데이터 모델: SQLite 스키마 v3

### 1-1. `place` 테이블 (재생성)
SQLite 3.35 미만에서는 `DROP COLUMN`이 안 된다(구형 Android 기기). 그래서 새 테이블을 만들어 복사한 뒤 바꿔 끼운다(7절).

```sql
CREATE TABLE place (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tripId INTEGER NOT NULL,
  placeOrder INTEGER NOT NULL,
  provider TEXT NOT NULL,          -- 'kakao' | 'google' | 'pin' | 'unlinked'
  providerPlaceId TEXT,            -- 카카오 id, 구글 place_id
  userQuery TEXT,                  -- 사용자가 검색창에 직접 친 문자열(카카오 재조회 키)
  userLabel TEXT,                  -- 사용자가 직접 쓴 이름. null이면 표시 시점에 이름을 받아 온다
  pinLat REAL,                     -- 사용자가 지도에서 직접 찍은 좌표만
  pinLng REAL,
  memo TEXT NOT NULL DEFAULT '',
  visitTime TEXT                   -- "HH:mm"
);
CREATE INDEX idx_place_trip ON place(tripId, placeOrder);
```

| 필드 | 저장 근거 |
|---|---|
| `providerPlaceId`(구글) | [약관] Places 정책: "The place ID ... is exempt from the caching restrictions. You can therefore store place ID values indefinitely." https://developers.google.com/maps/documentation/places/web-service/policies |
| `providerPlaceId`(카카오) | [포럼] 장소 ID와 URL은 카카오맵 연결 용도로 저장할 수 있다. https://devtalk.kakao.com/t/api-1/152308 , https://devtalk.kakao.com/t/api-id/152228 . URL은 저장하지 않고 ID로 만든다(`https://place.map.kakao.com/{id}`). |
| `userQuery` | [포럼] "사용자가 직접 입력한 쿼리 외에 카카오맵 API 호출을 통해 응답받은 결과를 저장하여 반복 사용하는 것은 허용하지 않습니다"는 사용자 입력 쿼리 자체를 예외로 둔다(https://devtalk.kakao.com/t/faq-api/125610 계열). **응답 속 상호를 검색어로 저장하지 않는다.** |
| `userLabel`, `memo`, `visitTime` | 사용자 생성 데이터. [포럼] 독립적으로 쓴 별칭과 메모는 저장할 수 있다(152308). API 이름을 미리 채워 두는 방식은 금지한다: [포럼] "확인받거나 일부 수정해도 저장 가능한 정보가 되지 않는다". |
| `pinLat`/`pinLng` | 사용자가 지도 화면의 한 점을 직접 고른 입력값이다. 공급자 DB에서 온 값이 아니다. 해외는 저장 가능하다고 본다[추정]. 국내는 [포럼]의 "단말에서 직접 취득한 좌표" 허용 답변에 기댄다. 다만 SDK 탭 좌표가 여기에 해당하는지는 **[확인필요]**(8절 K1). 국내 저장은 플래그로 켜고 끈다(2-5). |

**저장하지 않는 필드와 근거:**
- 카카오 `place_name`, `address_name`, `road_address_name`, `x`/`y`, `category_*`, `phone`
  - [약관] 운영정책 제5조 제20호, 제30호 https://developers.kakao.com/terms/ko/site-policies
  - [포럼] "로컬 API 검색 결과를 기반으로 한 좌표는 … 확정하는 절차를 거치더라도 별도로 저장하여 활용할 수 없습니다" https://devtalk.kakao.com/t/api/153222
  - [포럼] "응답 데이터 원본 및 기반한 가공 데이터를 기기나 서버에 저장하여 사용하는 구조는 허용하지 않습니다" (152228)
- 카카오 `coord2address` 결과(길게 누르기 주소): 위와 같은 근거.
- 구글 `displayName`, `formattedAddress`: [약관] Places 정책의 금지 예시 "copy and save business names, addresses", ToS 3.2.3.
- 구글 `location`을 `place` 테이블에 저장하지 않는다. 30일 캐시만 허용되므로 별도 캐시 파일(1-3)에 둔다.
- 기존 열 `placeName`, `placeAddress`, `lat`, `lng`, `navigationUrl`: v3에서 없앤다.

### 1-2. `travel` 테이블
바꾸지 않는다. `placeName`, `lat`, `lng`, `bounds`는 Nominatim(OSM)에서 온 값이다. OSMF 지오코딩 가이드라인에 "individual geocoding results … may be stored"라고 되어 있다(biz-opendata 3-3, https://osmfoundation.org/wiki/Licence/Community_Guidelines/Geocoding_-_Guideline). **출처 표기는 추가해야 한다**(2-6).
`placeAddress`와 `navigationUrl` 열은 쓰지 않으니 그대로 둔다.

### 1-3. 구글 좌표 캐시: 별도 DB 파일
- 위치: `getApplicationCacheDirectory()/place_coord_cache.db` (path_provider)
  - Android의 `cacheDir`은 자동 백업 대상이 아니다.
  - iOS의 `Library/Caches`는 iCloud 백업 대상이 아니다.
  - 그래서 메인 DB(`getDatabasesPath()`, 백업됨)와 분리한다.
  - 지금 `AndroidManifest.xml`에는 `allowBackup` 설정이 없어서 기본값(켜짐)이다. 메인 DB에는 저장할 수 있는 데이터만 남기므로 메인 DB는 백업돼도 괜찮다.

```sql
CREATE TABLE google_coord (
  placeId TEXT PRIMARY KEY,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  fetchedAt INTEGER NOT NULL,      -- epoch ms
  expiresAt INTEGER NOT NULL       -- fetchedAt + 29일
);
```

- 근거: [약관] Service Specific Terms(Places) "up to 30 consecutive calendar days, after which Customer must delete". 시간대 차이를 고려해 하루 여유를 두고 29일로 한다.
- OS가 캐시 폴더를 지워도 괜찮다. 온라인에서 다시 받으면 된다.

### 1-4. 저장하지 않는 런타임 모델
- `ResolvedPlace { title, address, lat, lng, fetchedAt }`: 메모리에만 존재한다.
- 세션 캐시는 앱 프로세스가 끝나면 사라진다. 카카오 [포럼] "세션 동안 일시적으로 유지하는 것은 가능, 앱 재실행 후 불러와 쓰는 것은 불가"와 맞춘다.

---

## 2. 계층 구조 (lib/ 실제 경로 기준)

```
UI (screens/, components/)
  │  PlaceView(표시용: 저장값 + 해석 결과)
  ▼
store/pods_place_view.dart        ← Riverpod family: placeViewProvider(place)
  │
  ▼
services/place_resolver/          ← 공급자별 "다시 찾아 표시" 계층
  ├─ place_resolver.dart          (인터페이스 + PlaceResolution 결과 타입)
  ├─ kakao_place_resolver.dart    (검색어 + ID 매칭)
  ├─ google_place_resolver.dart   (place_id → Details, 좌표 캐시 사용)
  └─ session_place_cache.dart     (메모리 TTL 캐시)
  │
  ├─▶ services/service_search.dart (HTTP: 카카오·구글·Nominatim)
  └─▶ db/google_coord_cache.dart   (29일 좌표 캐시 파일)

db/travel_repository.dart → db/app_database.dart (v3)
```

### 2-1. 새로 만드는 파일
| 파일 | 내용 |
|---|---|
| `lib/domain/place_provider.dart` | `enum PlaceProvider { kakao, google, pin, unlinked }`, DB 문자열 변환 |
| `lib/domain/place_view.dart` | `PlaceView`: `ModelPlace` + `PlaceResolution`. `displayTitle`, `displayAddress`, `mapPoint`(nullable), `status`를 계산한다. 화면은 이 객체만 본다 |
| `lib/domain/map_pin.dart` | `MapPin { order, lat, lng, title }`. 지도 위젯 입력. 좌표가 없는 장소는 만들지 않고, 순서 번호는 원래 순서를 유지한다 |
| `lib/services/place_resolver/place_resolver.dart` | `abstract interface class PlaceResolver { Future<PlaceResolution> resolve(ModelPlace place, {required bool needTitle}); }`. `sealed class PlaceResolution`: `Resolved(ResolvedPlace)`, `NotFound`, `Offline`, `QuotaExceeded`, `Unlinked` |
| `lib/services/place_resolver/kakao_place_resolver.dart` | 4절 알고리즘 |
| `lib/services/place_resolver/google_place_resolver.dart` | 5절 알고리즘 |
| `lib/services/place_resolver/session_place_cache.dart` | `Map<String, ({ResolvedPlace value, DateTime at})>`. 키는 `provider:id`. 카카오 TTL 60분, 구글 TTL 60분(공급자별 상수). 디스크에 쓰지 않는다 |
| `lib/db/google_coord_cache.dart` | 캐시 DB 열기, `get(placeId)`(만료된 값은 반환하지 않음), `put`, `purgeExpired()`(앱 시작 시 `main.dart`에서 호출) |
| `lib/store/pods_place_view.dart` | `@riverpod Future<PlaceResolution> placeResolution(Ref, ModelPlace)`, `sessionPlaceCacheProvider`(keepAlive), `googleCoordCacheProvider`(keepAlive) |
| `lib/screens/screen_data_sources.dart` | 출처와 라이선스 화면: OpenStreetMap(© OpenStreetMap contributors, /copyright 링크), Google, "카카오맵 오픈 API". 홈 메뉴에서 들어간다 |

### 2-2. 고치는 파일
| 파일 | 변경 |
|---|---|
| `lib/db/app_database.dart` | `schemaVersion = 3`, `_migrateToV3`(7절) |
| `lib/db/model/model_place.dart` | 필드 교체(`provider`, `providerPlaceId`, `userQuery`, `userLabel`, `pinLat`, `pinLng`, `memo`, `visitTime`). `placeName`, `placeAddress`, `lat`, `lng`를 삭제한다. `_htmlTagPattern` 처리도 없앤다. `toBackupJson`을 v2로 바꾼다 |
| `lib/domain/place_candidate.dart` | 메모리 전용 후보로 유지한다(표시용 title, address, lat, lng). 여기에 `provider`, `providerPlaceId`, `userQuery`, `pinLat`/`pinLng`(사용자가 찍은 경우만)를 더한다. `fromKakao`는 `id`를 읽고, `fromGoogle`은 `id`를 읽는다. `fromKakaoAddress`는 `pin` 좌표를 넘긴다 |
| `lib/services/service_search.dart` | `_googleFieldMask`에 `places.id`를 더한다. `getGooglePlaceDetails(placeId, {required List<String> fields, required String languageCode})`를 추가한다(`GET /v1/places/{id}`, 필드 마스크는 호출마다 따로). `searchKakao`에 `x`, `y`, `radius`, `page`, `size` 선택 인자를 더하고 `meta.is_end`를 돌려준다. HTTP 429는 `QuotaExceededException`으로 구분한다 |
| `lib/db/travel_repository.dart` | `addPlace(tripId, NewPlace)`: 허용 필드만 insert한다. `updatePlaceDetail`에 `userLabel`을 추가한다. `exportBackup` v2, `importBackup` v1·v2(7절) |
| `lib/store/current_travel/pods_current_travel.dart` | `addPlace`와 `updatePlaceDetail` 시그니처를 따라 바꾼다 |
| `lib/screens/screen_search.dart` | 사용자가 친 검색어를 `candidate.userQuery`로 함께 넘긴다. 구글 결과 목록에 Google 출처 표기를 붙인다(지도 밖에 Places 결과를 보여 주므로) |
| `lib/screens/screen_map.dart` | `onLongPressMap`: 국내는 핀 저장 흐름, 해외는 "이 지점 저장" + 주변 구글 후보(3절). `onTapPlace`: 좌표가 있을 때만 카메라를 이동한다. 상세 시트에 `PlaceView`를 넘긴다. 공유 텍스트도 `PlaceView`로 만든다 |
| `lib/components/ui/bot_sheet_save_place.dart` | "내가 부를 이름" 입력란을 추가한다(빈칸, API 이름은 placeholder 회색 글씨로만). 길게 누르기로 만든 후보면 "찍은 위치를 저장" 안내를 띄운다 |
| `lib/components/ui/bot_sheet_place_detail.dart` | 실시간 상호·주소와 상태 칩(오프라인 / 찾을 수 없음 / 쿼터 초과)을 보여 준다. 라벨 편집, "카카오맵에서 보기" / "Google 지도에서 보기" 버튼을 둔다 |
| `lib/components/ui/list/list_places.dart` | 제목: `userLabel` → 실시간 title → "장소 N"(l10n). 보조 줄: 시각과 메모가 있으면 그것을, 없으면 실시간 주소를 쓴다(오프라인이면 생략) |
| `lib/components/map/trip_map.dart`, `map_kakao.dart`, `map_google.dart` | 입력을 `List<ModelPlace>`에서 `List<MapPin>`으로 바꾼다. 경로선은 **연속해서 좌표가 있는 구간끼리만** 잇는다(좌표 없는 장소에서 끊음). 마커 번호는 `MapPin.order`를 쓴다. `placesDrawKey`는 `order:lat:lng`로 만든다 |
| `lib/utils/camera_math.dart` | `fitCameraToPins(List<MapPin>)`. 핀이 없으면 여행지 카메라로 돌아간다(기존 동작) |
| `lib/domain/map_view_model.dart` | `SearchedMarker`는 그대로 둔다(메모리 전용, 화면 표시용) |
| `lib/services/service_navigation.dart` | `buildPlaceUri(PlaceView)`, `buildDirectionsUri(PlaceView)`(3-6) |
| `lib/services/service_share.dart` | 라벨, 시각, 메모, 지도 링크를 넣는다. 실시간 주소를 넣을지는 [확인필요](K6, G4). 확인 전에는 넣지 않는다 |
| `lib/main.dart` | 시작할 때 `GoogleCoordCache.purgeExpired()`를 호출한다 |
| `lib/constant/constant.dart` | `kGoogleCoordCacheDays = 29`, `kSessionCacheTtl`, `kKakaoMaxResolvePages = 3`, `kStoreKoreaPinCoordinates`(국내 핀 저장 플래그, 2-5) |
| `lib/l10n/app_ko.arb`, `app_en.arb` | "장소 {n}", "위치를 다시 연결해 주세요", "오프라인: 이름과 주소는 연결되면 보여요", "장소를 찾을 수 없어요", "내가 부를 이름", "찍은 위치 저장", 출처 화면 문구 |
| `lib/screens/screen_home.dart` | 메뉴에 "데이터 출처" 항목을 추가한다 |

### 2-3. `PlaceView` 표시 규칙 (UI 공통)
```text
displayTitle  = userLabel ?? resolved?.title ?? l10n.placeN(order)
displayAddress = resolved?.address            // 저장값 없음
mapPoint      = pin ?? resolved(live 좌표) ?? googleCoordCache(유효)
status        = online/resolved | offline | notFound | quotaExceeded | unlinked
```
- `mapPoint`의 우선순위는 "사용자 핀 → 실시간 → 29일 캐시"다.
- 카카오 실시간 좌표는 세션 캐시에만 있고 디스크에는 없다.

### 2-4. 네트워크와 오프라인 판단
- 연결 상태 패키지는 추가하지 않는다.
- 요청이 실패(`SearchException`의 네트워크 오류나 타임아웃)하면 `Offline`으로 처리한다. 그 세션에서 같은 장소는 30초 동안 다시 시도하지 않는다(백오프).

### 2-5. 국내 사용자 핀 좌표 플래그
- `kStoreKoreaPinCoordinates = true`를 기본값으로 둔다[추정]. 카카오 로컬 API 응답이 아니라 사용자가 고른 화면 지점이기 때문이다.
- 카카오가 K1 질문에 "불가"로 답하면 `false`로 바꾼다. 그러면 국내 `pin` 장소는 라벨과 메모만 남는다. 기존 국내 핀 좌표는 다음 마이그레이션에서 지운다.
- **카카오 검색 결과 마커를 다시 찍어 확정하는 UI는 만들지 않는다.** [포럼]이 "검색 결과 위치를 다시 선택해 저장하는 것도 … 허용되지 않습니다"라고 답했다.

### 2-6. 출처 표기
- OSM(여행지 검색): 현재 앱에 표기가 없다. 반드시 추가한다.
- Google: 검색 결과 목록과 상세 시트에 넣는다.
- 카카오: [포럼]에서 안내한 "카카오맵 오픈 API" 문구를 앱 정보 화면에 넣는다.

---

## 3. 화면별 동작

### 3-1. 검색 → 저장
| 단계 | 국내 | 해외 |
|---|---|---|
| 검색 | `searchKakao(query)`. 결과(이름, 주소, 좌표)를 화면과 임시 마커에 보여 준다(메모리) | `searchGoogleText`에 필드 `places.id,places.displayName,places.formattedAddress,places.location`(Text Search Pro) |
| 후보 선택 | 저장 시트: 상호와 주소를 보여 주고, "내가 부를 이름"은 빈칸(placeholder=상호) | 같다 |
| 저장 | `provider=kakao`, `providerPlaceId=id`, `userQuery=검색어`, `userLabel=입력값 또는 null` | `provider=google`, `providerPlaceId=place_id`, `userLabel`. 그리고 응답 좌표를 **캐시 파일에** `put`한다(29일) |
| 저장 직후 | 선택한 결과를 세션 캐시에 넣어 바로 표시한다(추가 호출 없음) | 같다 |

### 3-2. 지도 길게 누르기
- **국내:**
  - 누른 좌표로 `coord2address`를 호출해 주소를 보여 준다(메모리).
  - 저장하면 `provider=pin`, `pinLat`/`pinLng`=누른 좌표, `userLabel`=입력값이 들어간다.
  - 주소는 저장하지 않는다. 상세를 열 때 `coord2address`를 다시 호출한다.
- **해외:** 시트에 두 갈래를 보여 준다.
  - (a) "이 지점 저장": `pin`. 누른 좌표는 사용자 데이터로 저장한다.
  - (b) 주변 구글 후보(현행 Nearby): 고르면 3-1 해외와 같이 저장한다.

### 3-3. 일정 목록 (`list_places.dart`)
- 들어가는 즉시 저장값만으로 그린다(라벨 또는 "장소 N", 시각, 메모, 순서).
- 각 행은 `placeResolutionProvider(place)`를 비동기로 구독한다.
  - 온라인이면 상호와 주소가 채워진다.
  - 오프라인이면 그대로 두고 회색 "오프라인" 칩을 붙인다.
  - 못 찾으면 "찾을 수 없음" 칩과 "다시 연결" 동작을 보여 준다.
- `userLabel`이 있는 행은 제목 조회를 생략한다(`needTitle: false`). 구글은 이 경우 Essentials(location)만 호출하거나, 유효한 캐시가 있으면 아무 호출도 하지 않는다.

### 3-4. 지도 마커와 경로
- 일차의 `PlaceView` 목록에서 `mapPoint`가 있는 것만 `MapPin`으로 만든다.
- 경로는 좌표가 연속된 구간만 잇는다. 예: 1-2-[3 없음]-4-5 → 1-2, 4-5 두 선.
- 카메라는 `fitCameraToPins`로 잡는다.
- 해석이 끝나 좌표가 생기면 핀을 다시 그린다. `placesDrawKey`가 바뀌기 때문이다.

### 3-5. 상세 시트
- 위쪽: `displayTitle`. 라벨이 있으면 그 아래에 실시간 상호를 작은 글씨로 보여 준다.
- 실시간 주소, 상태 칩.
- 편집: 라벨, 메모, 시각, 일차.
- 버튼:
  - 길찾기
  - "카카오맵에서 보기"(`https://place.map.kakao.com/{id}`)
  - "Google 지도에서 보기"
  - 해외 `NotFound`이면 "다시 검색해 연결" → 검색 화면을 연다. 이전 상호를 미리 채우지 않는다. 결과를 고르면 같은 행의 provider와 ID를 갱신한다.

### 3-6. 길찾기와 링크 (`service_navigation.dart`)
| 대상 | URI |
|---|---|
| 카카오 장소 | `https://place.map.kakao.com/{id}` (보기) |
| 카카오 길찾기 | `https://map.kakao.com/link/to/{id}`. 장소 ID 형식은 **[확인필요]**(K4). 확인 전 대안은 `link/to/{라벨},{pinLat},{pinLng}`이며 사용자 핀이 있을 때만 쓴다. **카카오 응답 좌표를 링크에 넣지 않는다**([포럼] 153222: 로컬 API 좌표를 외부로 전달하지 말 것) |
| 구글 장소 | `https://www.google.com/maps/search/?api=1&query={라벨 또는 '장소'}&query_place_id={id}` (키 필요 없음, 무료) |
| 구글 길찾기 | `https://www.google.com/maps/dir/?api=1&destination={라벨}&destination_place_id={id}` |
| 핀 | 기존 좌표 방식(사용자 좌표) |

### 3-7. 공유 텍스트 (`service_share.dart`)
- 형식: `1. 09:00 {라벨 또는 '장소 1'} {지도 링크}` 그리고 메모 줄.
- 실시간 상호와 주소는 K6과 G4의 답을 받을 때까지 넣지 않는다. 지도 링크를 열면 받는 사람이 상호를 볼 수 있으므로 정보 손실은 작다.

### 3-8. 백업
7-2절을 따른다. 내보내기 파일에는 캐시 좌표와 API 값이 들어가지 않는다.

### 3-9. 온라인과 오프라인 요약
| 화면 요소 | 온라인 | 오프라인(해외) | 오프라인(국내) |
|---|---|---|---|
| 목록 제목 | 라벨 또는 실시간 상호 | 라벨 또는 "장소 N" | 같다 |
| 주소 | 실시간 | 없음 | 없음 |
| 마커와 경로 | 전부 | 29일 안의 캐시와 핀 | 핀만 |
| 길찾기 링크 | 됨 | 링크는 만들어진다(외부 앱이 오프라인이면 실패) | 같다 |
| 지도 배경 타일 | 됨 | SDK 타일 캐시에 따라 다르다. 보장할 수 없다[추정] | 같다 |

---

## 4. 국내 카카오: ID로 다시 찾기

### 4-1. 알고리즘 (`kakao_place_resolver.dart`)
```text
resolve(place):
  if session cache hit(kakao:id) → Resolved
  key = place.userQuery ?? place.userLabel        // 둘 다 사용자 입력
  if key == null → NotFound(재연결 유도)
  center = place.pin ?? travel(lat,lng)           // 여행지 좌표는 OSM 값이라 저장 가능
  for page in 1..3:                               // 카카오는 최대 45건(15×3)
     res = searchKakao(key, x=center.lng, y=center.lat, radius=20000, sort=accuracy, page, size=15)
     cache 모든 결과 into session cache (같은 검색어의 다른 장소도 바로 해석됨)
     if res contains id → Resolved
     if res.meta.is_end → break
  → NotFound
```
- 결과는 저장한 ID와 **정확히 일치하는 것만** 쓴다. 이름이 같은 다른 장소로 자동으로 바꾸지 않는다(Codex 지적).
- 같은 `userQuery`를 가진 장소가 여러 개면 요청을 하나로 합친다(진행 중인 Future 공유).
- `NotFound`인 경우:
  - 폐업했거나 검색 순위가 바뀐 것일 수 있다.
  - 상세 시트에서 "카카오맵에서 보기"(ID 링크)는 계속 열린다. 카카오맵 앱이 ID로 장소를 연다.
  - "다시 검색해 연결"로 사용자가 다시 고르게 한다.
- HTTP 429(쿼터 초과)이면 `QuotaExceeded`. 라벨과 링크로 표시하고, 그 세션에서는 더 호출하지 않는다.
- 길게 누르기 핀(`provider=pin`)은 `coord2address`(핀 좌표)로 주소만 다시 받는다.

### 4-2. 호출 수와 쿼터
- 쿼터: 키워드·카테고리 장소 검색은 **하루 100,000건 무료, 초과분 건당 2원**(biz-license, 공식 쿼터 페이지 원문 https://developers.kakao.com/docs/ko/getting-started/quota). 교차 검토에서 의심했던 "10원"은 검색 요약에서 나온 값이라 철회한다.
- 호출 수 추정[추정]: 세션당 국내 장소 하나에 평균 1.3회(대부분 1페이지에서 찾음). 검색어가 같으면 합쳐진다.
  - 일 활성 사용자(DAU) 1,000명 × 하루 여행 2개 열람 × 국내 장소 10곳 × 1.3 = **26,000건/일 → 무료**
  - 무료 한도를 넘는 시점은 DAU 약 3,800명이다. 넘으면 초과 1만 건당 2만 원.
- 줄이는 방법:
  - 세션 캐시(60분)
  - 화면에 보이는 일차만 해석한다(탭을 바꿀 때 해석)
  - 라벨이 있고 핀도 있으면 목록에서는 해석하지 않는다(상세를 열 때만)
- 서버 프록시(1단계 이후): 키를 숨기고 기기별 호출 상한을 두는 용도다. **서버에 응답을 저장하거나 캐시하지 않는다.** [포럼]이 "데이터의 서버 저장은 불가"라고 답했다.

### 4-3. 한계
- 오프라인에서는 사용자 핀이 없는 장소의 이름, 주소, 위치를 알 수 없다.
- 국내 여행은 대부분 통신이 되는 환경이라 체감 손실은 해외보다 작다[추정]. 그래도 지하나 산간 지역에서는 마커가 빠진다.

---

## 5. 해외 구글: place_id + Details, 좌표 캐시를 넣을지

### 결론: **29일 좌표 캐시를 넣는다.** 단 아래 네 가지 조건을 지킨다.
1. **별도 캐시 파일**을 쓴다(1-3). OS 백업과 백업 JSON 모두에서 뺀다. Codex 지적 반영.
2. **앱을 켤 때 만료분을 지우고, 읽을 때도 만료를 확인한다.** 앱을 오래 켜지 않은 기기에 만료 좌표가 남아 있을 수 있지만 앱이 쓰지 않는다. 엄격한 해석은 G1로 문의한다.
3. **갱신은 사용자가 화면에서 본 장소만** 한다. 화면을 볼 때 캐시가 없거나 만료된 장소만 조회한다. 열람만으로 기한을 늘리지 않는다. 기한은 새 응답을 받았을 때만 새로 시작한다.
4. **출발 전 알림이나 백그라운드로 여행 전체를 미리 받아 두지 않는다**(ToS 3.2.3 prefetch 금지). 교차 검토에서 내 원안을 철회한 부분이다.

### 이유
- 캐시를 빼면 해외 오프라인에서 마커와 경로가 전혀 그려지지 않는다. 앱의 핵심 니즈(해외에서 일정 보기)가 무너진다.
- 30일 캐시는 약관이 명시적으로 허용한 예외다. 회색지대가 아니다.
- Codex의 "첫 버전은 디스크 캐시 없이" 안은 남는 위험(장기 미실행 기기)을 0으로 만든다. 하지만 그 대가가 핵심 기능 상실이라 비례하지 않는다. 남는 위험은 G1 문의로 다룬다.

### 호출 설계 (`google_place_resolver.dart`)
| 상황 | 필드 마스크 | SKU(2025-03 가격표) |
|---|---|---|
| 라벨이 있고 캐시가 유효 | 호출 없음 | $0 |
| 라벨이 있고 캐시 없음 또는 만료 | `location` | Place Details Essentials. 월 1만 건 무료, 이후 $5/1천 |
| 라벨이 없거나 상세 시트를 염 | `displayName,formattedAddress,location` | Place Details Pro. 월 5천 건 무료, 이후 $17/1천 |
| place_id 확인만 | `id` | Essentials (IDs Only), 무료 |

- `displayName`이 Pro 등급이라는 점은 data-fields 페이지에서 확인해야 한다[확인필요]. 필드 등급이 섞이면 가장 높은 등급으로 과금된다.
- 응답을 받으면 `location`을 캐시 파일에 `put`하고(29일 다시 시작), 이름과 주소는 세션 캐시에만 둔다.
- 404나 `NOT_FOUND`이면 상태를 `NotFound`로 두고 "다시 검색해 연결"을 띄운다. place_id 갱신은 IDs Only 호출로 시도할 수 있다(무료).
- 비용 예[추정]: 해외 장소를 하루 여행 화면에서 50곳씩 보는 사용자가 월 1,000명.
  - 라벨이 있는 장소는 29일에 한 번만 Essentials 호출이 필요하다. 월 수천 건이라 무료 범위다.
  - 라벨이 없는 장소는 세션마다 Pro 호출이 생긴다. 월 5만 건이면 약 $765, 2만 건이면 약 $255.
  - → **라벨 입력을 유도하는 UX가 비용을 직접 줄인다.** 저장 시트의 라벨 입력란에 포커스를 주고 placeholder를 보여 준다.

---

## 6. 오프라인 지도에서 좌표를 최대한 살리는 방법과 한계

| 좌표 출처 | 저장 가능성 | 국내 | 해외 |
|---|---|---|---|
| 사용자가 찍은 핀 | 사용자 데이터 | 플래그(2-5). K1 답에 따름 | 됨 |
| 구글 Details `location` | 29일 | - | 됨(캐시 파일) |
| 카카오 응답 `x`/`y` | **안 됨** | 세션 메모리에서만 | - |
| 카카오 주소를 공공 API로 변환한 좌표 | **보류.** [포럼] 152228이 "기반한 가공 데이터"도 저장 불가라고 답했다. K2로 문의 | 답이 오기 전에는 쓰지 않는다 | - |
| 사용자가 직접 입력한 주소를 공공 API로 변환한 좌표(예: 예약 확인서의 주소) | 독립 출처라 저장 가능[추정] | 보조 기능 후보(2단계) | - |
| 현장 GPS로 "여기 저장" | 단말 직접 취득 좌표, [포럼] 허용 | 보조 기능 후보(geolocator 패키지 필요) | 됨 |
| TourAPI, Overture | 저장 가능(이용허락범위 제한 없음, CDLA) | 제약상 보조로만 쓴다 | 보조 |

**사용자에게 정직하게 알릴 것:**
- 해외: "마지막으로 온라인에서 연 날부터 29일 동안 오프라인 지도에 표시돼요." 상세 시트에 남은 기간을 보여 준다.
- 국내: "오프라인 지도에는 직접 찍은 핀만 표시돼요. 장소 이름은 연결되면 보여요."
- 여행 시작일(`travel.startDate`)이 다가오면 앱 **안에서만** 배너로 "출국 전에 이 여행을 한 번 열어 두세요"라고 안내한다. 사용자가 직접 열어야 갱신된다. 푸시나 백그라운드 갱신은 하지 않는다.
- 지도 배경 타일은 SDK에 달려 있어 오프라인 표시를 보장할 수 없다. 타일이 없어도 번호 마커와 경로는 빈 배경 위에 그려진다[추정].

---

## 7. 기존 데이터 마이그레이션과 백업 JSON v2

### 7-1. DB v2 → v3 (`_migrateToV3`, 한 트랜잭션)
기존 행에는 출처, 공급자 ID, 받은 시각이 없다. 과거 네이버 응답(`<b>` 태그 흔적)도 섞여 있다. 그래서 **출처를 추정하지 않고 지운다**(교차 검토 2-2, [포럼] 152308 "재사용을 중단하고 삭제").

```sql
CREATE TABLE place_v3 ( ...1-1 스키마... );
INSERT INTO place_v3 (id, tripId, placeOrder, provider, memo, visitTime)
  SELECT id, tripId, placeOrder, 'unlinked', COALESCE(memo,''), visitTime FROM place;
DROP TABLE place;
ALTER TABLE place_v3 RENAME TO place;
CREATE INDEX idx_place_trip ON place(tripId, placeOrder);
```
- 트랜잭션이 끝난 뒤 `VACUUM`을 실행한다. 지운 상호, 주소, 좌표가 DB 파일의 빈 페이지에 남지 않게 하기 위해서다. sqflite의 `onUpgrade`는 트랜잭션 안에서 돌기 때문에 VACUUM은 `open()` 직후 한 번만 실행한다. 버전 플래그는 `PRAGMA user_version` 확인 후 별도 키로 관리한다.
- `travel` 테이블은 그대로 둔다(OSM 값).
- UI: `unlinked` 장소는 "장소 N · 위치를 다시 연결해 주세요"로 표시한다. 메모와 시각, 일차 순서는 남는다. 탭하면 빈 검색 화면이 열리고, 고르면 같은 행이 갱신된다.
- 첫 실행 때 한 번 안내한다: "약관에 맞춰 저장 방식을 바꿨어요. 장소 N곳의 위치를 다시 연결해 주세요."
- 아직 배포 전으로 보이므로 실제 영향은 개발자 본인 데이터뿐이다[추정].

### 7-2. 백업 JSON v2 (`travel_repository.dart`의 `exportBackup`)
```json
{
  "format": "<기존 _backupFormat>",
  "version": 2,
  "exportedAt": "2026-12-10T…",
  "attribution": ["© OpenStreetMap contributors (ODbL)"],
  "travels": [{
    "travelName": "…", "placeName": "…(OSM)", "lat": 0, "lng": 0, "bounds": {…}, "startDate": "…",
    "trips": [{
      "tripOrder": 1,
      "places": [{
        "provider": "kakao|google|pin|unlinked",
        "providerPlaceId": "…",
        "userQuery": "…",
        "userLabel": "…",
        "pinLat": 0, "pinLng": 0,
        "memo": "…", "visitTime": "09:00"
      }]
    }]
  }]
}
```

| 넣는다 | 넣지 않는다 |
|---|---|
| 일정 구조, 라벨, 메모, 시각, 사용자 검색어, 사용자 핀 좌표, 구글 place_id, 카카오 ID, 여행지(OSM, 출처 포함) | 구글 캐시 좌표(파일로 기기 밖에 나가면 30일 삭제 의무를 지킬 수 없음), API 상호·주소·좌표 |

- 국내 핀 좌표는 `kStoreKoreaPinCoordinates`가 false이면 넣지 않는다.
- **가져오기**: v1은 7-1과 같은 규칙으로 바꾼다(`unlinked`. 이름, 주소, 좌표는 버리고 메모와 시각은 남긴다). v2는 그대로 넣는다. v3 이상이면 거절한다(현행 로직 유지).
- 백업 파일은 사용자가 공유 시트로 직접 보관한다. 이미 밖으로 나간 v1 파일은 앱이 회수할 수 없다. 마이그레이션 안내에서 "새로 백업해 주세요"라고 알린다.

### 7-3. 출시 전 검증 항목
- v2 DB를 v3로 올리고 다시 실행한다.
- v1과 v2 JSON을 가져온다.
- 비행기 모드에서 국내와 해외 여행을 연다.
- 기기 시계를 30일 뒤로 바꿔 캐시가 만료되고 지워지는지 확인한다.
- 공유 텍스트와 백업 JSON에 금지 필드(상호, 주소, 응답 좌표)가 새지 않는지 확인한다(테스트로 키 검사).
- 카카오 429 응답을 흉내 낸다.
- 구글 404 응답을 흉내 낸다.

---

## 8. 남은 사업 리스크와 서면 문의

### 8-1. 리스크
| 리스크 | 정도 | 대응 |
|---|---|---|
| 카카오 DevTalk 답변은 구속력이 없고 답변끼리 엇갈린다(153222에 "기존 답변 재확인" 메모가 있음) | 중 | 아래 문의로 **서면 답변**(메일이나 제휴 회신)을 받아 보관한다. 안 되면 플래그로 끈다 |
| 국내 사용자 핀 좌표 저장이 불허될 수 있다 | 중 | `kStoreKoreaPinCoordinates` 끄기와 정리 마이그레이션 |
| 운영정책이 바뀐다(2026-04-20 개정, 2026-07-21 쿼터 방식 변경 이력) | 중 | 분기마다 약관 변경을 확인한다. 저장 정책을 상수와 플래그로 모아 둔다 |
| 제재는 키나 앱 이용 정지일 가능성이 가장 크다[추정]. 그러면 국내 검색 전체가 멈춘다 | 상 | 약관 준수가 최선이다. 키를 서버 프록시로 옮겨 교체를 쉽게 한다 |
| 유료화 시 카카오 FAQ의 "API 활용 기능에 대한 별도 과금 불가" | 중 | 유료 기능을 일정 편집, 협업, 오프라인 팩(독립 데이터)으로 정의한다. K7로 문의한다 |
| 구글 Pro 호출 비용이 라벨 없는 장소 수에 비례한다 | 중 | 라벨 유도 UX, 세션 캐시, 예산 알림과 쿼터 상한 |
| 구글 좌표 캐시가 장기 미실행 기기에 남는다 | 하 | 시작 시 삭제. G1 문의 |
| 저장 방식 변경으로 "이름이 안 보인다"는 불만 | 중 | 라벨 유도, 오프라인 안내 문구, 출국 전 열기 배너 |
| Google ToS가 공급자 혼합을 제한한다(구글 콘텐츠를 비구글 지도에 표시 금지) | 하 | 지금 구조(해외는 구글 지도만)를 유지한다 |
| 공식 출처 표기 누락(OSM) | 현재 위반 | 2-6 |

### 8-2. 카카오 문의
창구: DevTalk 지도/로컬 게시판(https://devtalk.kakao.com/c/map-api/101)과 제휴 문의(https://with.kakao.com). 앱 ID를 함께 적는다.

> 제목: [이용정책 문의] 여행 일정 앱의 장소 저장 방식 확인 요청 (앱 ID ○○○)
>
> 안녕하세요. 사용자 기기 안 SQLite에만 데이터를 저장하는 여행 일정 앱(서버 없음)을 운영하려고 합니다. 로컬 API 응답(장소명·주소·좌표)은 저장하지 않고 아래 방식으로 바꾸려 합니다. 항목별로 허용 여부를 답변 부탁드립니다.
>
> K1. 사용자가 카카오 지도 SDK 화면을 길게 눌러 고른 지점의 좌표(SDK가 화면 좌표를 변환한 값. 로컬 API 응답 아님)를 그 사용자 기기에 영구 저장하고 마커·경로 표시에 써도 되나요? 이 지점의 주소는 저장하지 않고 표시할 때마다 coord2address를 호출합니다.
>
> K2. 사용자가 키워드 검색 결과 1건을 고르면, 응답의 도로명주소를 메모리에서만 행정안전부 도로명주소 좌표 API에 넣어 얻은 좌표를 장소 ID와 함께 저장해도 되나요? (152228 답변의 "기반한 가공 데이터"에 해당하는지 확인을 원합니다.)
>
> K3. 장소 ID와 "사용자가 검색창에 직접 입력한 검색어"만 저장하고, 화면에 보일 때마다 같은 검색어로 키워드 검색을 실시간 호출해 ID가 같은 결과를 표시하려 합니다. 응답은 앱 실행 중 메모리에 최대 60분 유지하고 디스크에는 쓰지 않습니다. 허용되나요?
>
> K4. 길찾기·장소 보기 링크로 `https://map.kakao.com/link/to/{장소ID}`, `https://place.map.kakao.com/{장소ID}` 형식을 써도 되나요?
>
> K5. 사용자가 직접 보관하는 백업 파일(JSON)에 장소 ID, 사용자 검색어, 사용자가 쓴 별칭·메모를 넣어도 되나요?
>
> K6. 사용자가 공유 버튼을 눌렀을 때, 그 순간 실시간으로 받은 장소명·주소를 일정 텍스트에 넣어 OS 공유 시트로 보내도 되나요?
>
> K7. 앞으로 앱에 유료 구독(일정 협업·오프라인 기능)을 도입할 때, 카카오 지도·검색을 쓰는 화면이 유료 기능 안에 포함되면 "API 활용 기능에 대한 별도 과금"에 해당하나요?
>
> K8. 사용자가 선택한 장소에 한해 장소명·좌표를 기기에 저장하는 것을 별도 승낙(제휴)으로 받을 수 있는지, 조건과 절차를 알려 주세요.

### 8-3. Google 문의
창구: Google Maps Platform Sales(https://mapsplatform.google.com/contact-us/). 기술지원은 "can't grant exceptions"라고 하므로 Sales로 보낸다.

> Subject: Places API (New) caching questions for an on-device trip planner
>
> We build a mobile trip planner that stores data only in on-device SQLite (no server). We plan to store only place IDs, user-written labels/notes, and coordinates the user tapped on a Google Map. Could you confirm:
>
> G1. May we cache `location` from Place Details for up to 30 consecutive calendar days in the app's cache directory (excluded from OS backups)? Expired entries are deleted on next app launch and never read after expiry. Is a delay in deletion on devices where the app isn't launched acceptable?
>
> G2. When a user opens a trip screen, we request `location` (Essentials) only for the places on that screen whose cache is missing or expired. Does this count as prohibited pre-fetching? We never fetch in the background.
>
> G3. May we keep `displayName`/`formattedAddress` in memory for up to 60 minutes during an app session (never written to disk) to avoid repeated calls?
>
> G4. When the user taps "share", may the shared itinerary text include the place name obtained live at that moment, plus a Maps URL with `query_place_id`?
>
> G5. Is a coordinate the user selects by long-pressing a Google Map (not taken from any API response) considered Google Maps Content?
>
> G6. Is there a custom licensing option allowing storage of `displayName` and `location` for places a user explicitly saves, and what would the pricing be?

---

## 9. 구현 순서 (권장)
1. `app_database.dart` v3 마이그레이션 + `model_place.dart` + `travel_repository.dart`(addPlace, 백업 v2). 단위 테스트: 마이그레이션, 백업 v1과 v2, 금지 필드 누출 검사.
2. `service_search.dart` 확장(`places.id`, Details, 카카오 페이지·좌표 인자, 429 구분).
3. `place_resolver/` 세 파일 + `session_place_cache.dart` + `google_coord_cache.dart` + `pods_place_view.dart`. 테스트: 가짜 http 클라이언트로 ID 매칭, 페이지 넘김, 오프라인, 429, 만료.
4. UI: `list_places`, `trip_map` + 지도 두 개 + `camera_math`(MapPin), 저장 시트, 상세 시트, `screen_map` 길게 누르기, 공유와 길찾기.
5. 출처 화면, l10n, `main.dart`의 캐시 정리.
6. 카카오와 구글에 서면 문의를 보내고, 답에 따라 플래그를 정리한다.
7. 1단계 이후: 서버 프록시(키 보호와 호출 상한만, 응답 저장 없음).

## 10. 남은 미확인 사항
- K1~K8, G1~G6의 답.
- `displayName`의 SKU 등급(Pro로 알고 있음).
- `map.kakao.com/link/to/{id}` 형식(K4).
- Foursquare 캐시 조건이 보고서마다 다르다(biz-license "모든 필드 30일" vs 내 검색 "PAYG 캐시 불가"). 제약상 주안이 아니라 판단을 보류한다.
- sqflite iOS의 `getDatabasesPath()`가 iCloud 백업 대상인지는 문서로 확인하지 않았다(캐시를 분리하므로 설계에는 영향 없음).
