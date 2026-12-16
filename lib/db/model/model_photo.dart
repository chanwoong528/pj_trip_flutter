/// 일차에 넣은(확정한) 사진 한 장. 파일은 앱 문서 폴더의 JPEG 사본이다.
class ModelPhoto {
  const ModelPhoto({
    required this.id,
    required this.tripId,
    required this.filePath,
    required this.sortOrder,
    required this.createdAt,
    this.placeId,
  });

  final String id;
  final int tripId;

  /// 앱 문서 폴더 기준 상대 경로.
  final String filePath;
  final int sortOrder;
  final String createdAt;

  /// 개인 앨범에서만 쓰는 선택 라벨. 방문 여부나 사진의 소속을 바꾸지 않는다.
  final int? placeId;

  ModelPhoto withPlace(int? id) => ModelPhoto(
    id: this.id,
    tripId: tripId,
    filePath: filePath,
    sortOrder: sortOrder,
    createdAt: createdAt,
    placeId: id,
  );

  factory ModelPhoto.fromMap(Map<String, Object?> map) {
    return ModelPhoto(
      id: map['id'] as String,
      tripId: map['trip_id'] as int,
      filePath: map['file_path'] as String,
      sortOrder: map['sort_order'] as int,
      createdAt: map['created_at'] as String,
      placeId: map['taggedPlace'] as int?,
    );
  }
}

/// 초안을 어디서 만들었는지.
enum PhotoSource {
  camera,
  picker;

  static PhotoSource parse(Object? value) => value == PhotoSource.camera.name
      ? PhotoSource.camera
      : PhotoSource.picker;
}

/// 원본을 사진첩에 저장했는지.
enum PhotoGalleryState {
  pending,
  saved,
  failed,

  /// 사진첩에서 가져온 사진이라 다시 저장하지 않는다.
  notNeeded;

  static PhotoGalleryState parse(Object? value) => PhotoGalleryState.values
      .firstWhere((state) => state.name == value, orElse: () => failed);

  /// 사진첩에 원본이 없어 앱 파일이 유일한 원본인 상태.
  bool get isUnsaved => this == pending || this == failed;
}

/// 선택 목록에서의 상태. DB의 `is_selected` 값과 짝을 이룬다.
enum PhotoDraftSelection {
  selected(1),
  unselected(0),

  /// 확정(또는 선택 해제 후 확정)됐지만 사진첩 저장이 끝나지 않아 원본만 남긴 초안.
  settled(-1);

  const PhotoDraftSelection(this.dbValue);
  final int dbValue;

  static PhotoDraftSelection parse(Object? value) =>
      PhotoDraftSelection.values.firstWhere(
        (selection) => selection.dbValue == value,
        orElse: () => unselected,
      );
}

/// 찍었거나 가져와서 아직 확정하지 않은 사진 한 장.
class ModelPhotoDraft {
  const ModelPhotoDraft({
    required this.id,
    required this.tripId,
    required this.source,
    required this.filePath,
    required this.selection,
    required this.galleryState,
    required this.sortOrder,
    required this.createdAt,
  });

  final String id;
  final int tripId;
  final PhotoSource source;

  /// `photos/pending/` 아래의 원본(또는 재시도 뒤 남긴 JPEG) 상대 경로.
  final String filePath;
  final PhotoDraftSelection selection;
  final PhotoGalleryState galleryState;
  final int sortOrder;
  final String createdAt;

  bool get isSelected => selection == PhotoDraftSelection.selected;

  factory ModelPhotoDraft.fromMap(Map<String, Object?> map) {
    return ModelPhotoDraft(
      id: map['id'] as String,
      tripId: map['trip_id'] as int,
      source: PhotoSource.parse(map['source']),
      filePath: map['file_path'] as String,
      selection: PhotoDraftSelection.parse(map['is_selected']),
      galleryState: PhotoGalleryState.parse(map['gallery_state']),
      sortOrder: map['sort_order'] as int,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'trip_id': tripId,
    'source': source.name,
    'file_path': filePath,
    'is_selected': selection.dbValue,
    'gallery_state': galleryState.name,
    'sort_order': sortOrder,
    'created_at': createdAt,
  };
}
