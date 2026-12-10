// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pods_travel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$databaseHash() => r'1273287de1dc4f34b709f4e38d8048bdb150408a';

/// main()에서 연 DB로 override 한다.
///
/// Copied from [database].
@ProviderFor(database)
final databaseProvider = Provider<Database>.internal(
  database,
  name: r'databaseProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$databaseHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef DatabaseRef = ProviderRef<Database>;
String _$travelRepositoryHash() => r'69e3e861d76d0d5573735f5f0d370a790b64c8be';

/// See also [travelRepository].
@ProviderFor(travelRepository)
final travelRepositoryProvider = Provider<TravelRepository>.internal(
  travelRepository,
  name: r'travelRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$travelRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef TravelRepositoryRef = ProviderRef<TravelRepository>;
String _$travelListHash() => r'affab0fe67dbc6e41ac1da30844e154d7bdaab00';

/// 홈 화면의 여행 목록. 데이터가 바뀌면 invalidate 한다.
///
/// Copied from [travelList].
@ProviderFor(travelList)
final travelListProvider =
    AutoDisposeFutureProvider<List<ModelTravel>>.internal(
      travelList,
      name: r'travelListProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$travelListHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef TravelListRef = AutoDisposeFutureProviderRef<List<ModelTravel>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
