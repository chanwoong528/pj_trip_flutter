// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pods_current_travel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$currentTravelHash() => r'1fcdd87a2b7fd5f591a5567b405bd6754ec0f254';

/// 지도 화면에서 보고 있는 여행(일차·장소 포함).
///
/// 모든 변경은 Repository에 쓴 뒤 DB에서 다시 읽어 상태를 맞춘다.
///
/// Copied from [CurrentTravel].
@ProviderFor(CurrentTravel)
final currentTravelProvider =
    NotifierProvider<CurrentTravel, ModelTravel?>.internal(
      CurrentTravel.new,
      name: r'currentTravelProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$currentTravelHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$CurrentTravel = Notifier<ModelTravel?>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
