import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';

/// 일정에 저장한 방문 한 건.
///
/// 약관상 저장할 수 있는 값만 가진다: 공급자 장소 ID, 사용자가 친 검색어,
/// 사용자가 쓴 이름·메모·시각·분류, 사용자가 직접 찍은 핀. API가 돌려준 상호·주소·좌표는 없다.
class ModelPlace {
  const ModelPlace({
    required this.id,
    required this.tripId,
    required this.placeOrder,
    required this.provider,
    this.providerPlaceId,
    this.userQuery,
    this.userLabel,
    this.pin,
    this.pinSource,
    this.memo = '',
    this.visitTime,
    this.timeLocked = false,
    this.timeEstimated = false,
    this.userCategory,
    this.visited = false,
    this.routeLocked,
  }) : assert(!timeLocked || visitTime != null),
       assert(!timeEstimated || (visitTime != null && !timeLocked));

  final int id;
  final int tripId;
  final int placeOrder;
  final PlaceProvider provider;

  /// 카카오 장소 ID 또는 구글 place ID.
  final String? providerPlaceId;

  /// 사용자가 검색창에 직접 친 검색어. 비어 있으면 null.
  /// 카카오 장소를 다시 찾을 때, 그리고 이름을 정하지 않은 장소의 표시 이름으로 쓴다.
  final String? userQuery;

  /// 앱 밖으로 보낼 때 쓸 이름: 사용자 이름 → 사용자가 친 검색어. 둘 다 없으면 null.
  /// API 상호는 저장하지 않으므로 여기에 들어오지 않는다.
  String? get userGivenName => userLabel ?? userQuery;

  /// 사용자가 직접 쓴 이름. 비어 있으면 null.
  final String? userLabel;

  /// 직접 지정하거나 공유 일정에서 확인한 사용자 핀. 검색 응답 좌표는 제외한다.
  final GeoPoint? pin;
  final PinSource? pinSource;
  final String memo;

  /// 방문 예정 시각. "HH:mm" 형식, 미정이면 null.
  final String? visitTime;

  /// 다음 시간표 편집에서도 이 장소의 시각을 보호한다. 동선 순서 고정과는 별개다.
  final bool timeLocked;

  /// 이동·체류 시간에서 계산한 시각. 직접 지정하거나 고정한 약속과 구별한다.
  final bool timeEstimated;
  String? get appointment => timeEstimated ? null : visitTime;
  String? get displayTime => timeEstimated ? '≈ $visitTime' : visitTime;

  /// 사용자가 직접 고른 분류. 자동(카카오 실시간 분류)으로 두면 null.
  final PlaceCategory? userCategory;

  /// 실제로 다녀왔다고 표시한 장소. 예정 시각과는 별개다.
  final bool visited;

  /// null이면 출발지와 시간 지정 장소를 자동으로 고정한다.
  final bool? routeLocked;

  ModelPlace withVisitTime(String? time, {bool? locked, bool? estimated}) {
    final lock = time != null && (locked ?? timeLocked);
    return _copy(
      time,
      routeLocked,
      lock,
      time != null &&
          !lock &&
          (estimated ?? (time == visitTime && timeEstimated)),
    );
  }

  ModelPlace withRouteLock(bool? locked) =>
      _copy(visitTime, locked, timeLocked, timeEstimated);

  ModelPlace movedToDay(int day) =>
      _copy(appointment, routeLocked, timeLocked, false, day: day);

  ModelPlace _copy(
    String? time,
    bool? routeLock,
    bool timeLock,
    bool estimated, {
    int? day,
  }) => ModelPlace(
    id: id,
    tripId: day ?? tripId,
    placeOrder: placeOrder,
    provider: provider,
    providerPlaceId: providerPlaceId,
    userQuery: userQuery,
    userLabel: userLabel,
    pin: pin,
    pinSource: pinSource,
    memo: memo,
    visitTime: time,
    timeLocked: timeLock,
    timeEstimated: estimated,
    userCategory: userCategory,
    visited: visited,
    routeLocked: routeLock,
  );

  factory ModelPlace.fromMap(Map<String, dynamic> map) {
    final pinLat = map['pinLat'] as num?;
    final pinLng = map['pinLng'] as num?;
    return ModelPlace(
      id: map['id'] as int,
      tripId: map['tripId'] as int,
      placeOrder: (map['placeOrder'] as num?)?.toInt() ?? 0,
      provider:
          PlaceProvider.tryParse(map['provider']) ?? PlaceProvider.unlinked,
      providerPlaceId: map['providerPlaceId'] as String?,
      userQuery: _nonEmpty(map['userQuery'] as String?),
      userLabel: _nonEmpty(map['userLabel'] as String?),
      pin: pinLat == null || pinLng == null
          ? null
          : GeoPoint(pinLat.toDouble(), pinLng.toDouble()),
      pinSource: PinSource.tryParse(map['pinSource']),
      memo: map['memo'] as String? ?? '',
      visitTime: map['visitTime'] as String?,
      timeLocked: map['timeLocked'] == 1,
      timeEstimated: map['timeEstimated'] == 1,
      userCategory: PlaceCategory.tryParse(map['userCategory']),
      visited: map['visited'] == 1,
      routeLocked: map['routeLocked'] == null ? null : map['routeLocked'] == 1,
    );
  }

  /// 백업 JSON v2의 장소 항목. 저장한 값만 그대로 내보낸다.
  Map<String, dynamic> toBackupJson() => {
    'provider': provider.dbValue,
    'providerPlaceId': providerPlaceId,
    'userQuery': userQuery,
    'userLabel': userLabel,
    'pinLat': pin?.lat,
    'pinLng': pin?.lng,
    'pinSource': pinSource?.dbValue,
    'memo': memo,
    'visitTime': visitTime,
    if (timeLocked) 'timeLocked': true,
    if (timeEstimated) 'timeEstimated': true,
    'userCategory': userCategory?.dbValue,
    if (visited) 'visited': true,
    if (routeLocked != null) 'routeLocked': routeLocked,
  };
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
