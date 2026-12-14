/// 앱이 쓰는 장소 분류. DB·백업 JSON에는 [dbValue]로 쓴다.
///
/// DB에는 사용자가 직접 고른 분류만 저장한다.
/// 카카오가 준 분류는 [categoryFromKakao]로 바꿔 메모리에서만 표시한다(저장 금지).
enum PlaceCategory {
  /// 먹거리(음식점).
  food('food'),

  /// 마실거리(카페).
  drink('drink'),

  /// 볼거리(관광 명소·문화시설·공원).
  sight('sight'),

  /// 잘 곳(숙박).
  stay('stay'),

  /// 살거리(쇼핑·시장).
  shop('shop'),

  /// 이동(역·터미널·공항·주차장·주유소).
  move('move'),

  /// 기타.
  etc('etc');

  const PlaceCategory(this.dbValue);

  final String dbValue;

  /// 모르는 값이면 null.
  static PlaceCategory? tryParse(Object? value) {
    for (final category in values) {
      if (category.dbValue == value) return category;
    }
    return null;
  }
}

/// 카카오 `category_group_code` → 앱 분류.
const Map<String, PlaceCategory> _kakaoGroupCodeCategories = {
  'FD6': PlaceCategory.food,
  'CE7': PlaceCategory.drink,
  'AT4': PlaceCategory.sight,
  'CT1': PlaceCategory.sight,
  'AD5': PlaceCategory.stay,
  'MT1': PlaceCategory.shop,
  'CS2': PlaceCategory.shop,
  'SW8': PlaceCategory.move,
  'PK6': PlaceCategory.move,
  'OL7': PlaceCategory.move,
};

/// group code가 비었을 때 `category_name`("여행 > 관광,명소 > 해수욕장")에서 찾을 낱말.
/// 위에서부터 먼저 맞는 것을 쓴다.
/// - 카카오는 카페를 "음식점 > 카페"로 두므로 카페를 음식점보다 먼저 본다.
/// - "역"은 "역사관"(문화시설)에도 들어 있으므로 이동을 볼거리보다 뒤에 둔다.
const List<(PlaceCategory, List<String>)> _kakaoNameKeywords = [
  (PlaceCategory.drink, ['카페']),
  (PlaceCategory.food, ['음식점']),
  (PlaceCategory.stay, ['숙박']),
  (PlaceCategory.shop, ['쇼핑', '시장', '백화점', '아울렛', '면세점']),
  (PlaceCategory.sight, ['관광', '명소', '문화', '해수욕장', '공원']),
  (PlaceCategory.move, ['교통', '역', '터미널', '공항']),
];

/// 카카오 장소 분류를 앱 분류로 바꾼다. 화면 표시 전용이고 결과를 저장하지 않는다.
///
/// group code를 먼저 보고, 비었거나 모르는 값이면 category_name의 낱말을 본다.
/// 둘 다 맞지 않으면 [PlaceCategory.etc].
PlaceCategory categoryFromKakao(String? groupCode, String? categoryName) {
  final codeCategory = _kakaoGroupCodeCategories[groupCode?.trim()];
  if (codeCategory != null) return codeCategory;

  final name = categoryName ?? '';
  if (name.isEmpty) return PlaceCategory.etc;
  for (final (category, keywords) in _kakaoNameKeywords) {
    if (keywords.any(name.contains)) return category;
  }
  return PlaceCategory.etc;
}
