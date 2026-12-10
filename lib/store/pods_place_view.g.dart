// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pods_place_view.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$googleCoordCacheHash() => r'dd44c7955c060896af6e07d90c8dfd915f8d35b0';

/// main()에서 연 구글 좌표 캐시로 override 한다.
///
/// Copied from [googleCoordCache].
@ProviderFor(googleCoordCache)
final googleCoordCacheProvider = Provider<GoogleCoordCache>.internal(
  googleCoordCache,
  name: r'googleCoordCacheProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$googleCoordCacheHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef GoogleCoordCacheRef = ProviderRef<GoogleCoordCache>;
String _$serviceSearchHash() => r'b688196f57924d66cea3b879247346194bd3ec7a';

/// See also [serviceSearch].
@ProviderFor(serviceSearch)
final serviceSearchProvider = Provider<ServiceSearch>.internal(
  serviceSearch,
  name: r'serviceSearchProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$serviceSearchHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ServiceSearchRef = ProviderRef<ServiceSearch>;
String _$sessionPlaceCacheHash() => r'fc9e524b59637f03ca35049521e6c4db274893ec';

/// 앱이 켜져 있는 동안만 유지되는 API 응답 캐시(메모리).
///
/// Copied from [sessionPlaceCache].
@ProviderFor(sessionPlaceCache)
final sessionPlaceCacheProvider = Provider<SessionPlaceCache>.internal(
  sessionPlaceCache,
  name: r'sessionPlaceCacheProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$sessionPlaceCacheHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SessionPlaceCacheRef = ProviderRef<SessionPlaceCache>;
String _$placeResolverHash() => r'c7821d97f319deb966a61a03c051792c586ae4ea';

/// See also [placeResolver].
@ProviderFor(placeResolver)
final placeResolverProvider = Provider<PlaceResolver>.internal(
  placeResolver,
  name: r'placeResolverProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$placeResolverHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PlaceResolverRef = ProviderRef<PlaceResolver>;
String _$placeResolutionHash() => r'b1d70f62fc1aee46abc811c74ea89ca202c5ac12';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
///
/// Copied from [placeResolution].
@ProviderFor(placeResolution)
const placeResolutionProvider = PlaceResolutionFamily();

/// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
///
/// Copied from [placeResolution].
class PlaceResolutionFamily extends Family<AsyncValue<PlaceResolution>> {
  /// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
  ///
  /// Copied from [placeResolution].
  const PlaceResolutionFamily();

  /// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
  ///
  /// Copied from [placeResolution].
  PlaceResolutionProvider call(ResolveRequest request) {
    return PlaceResolutionProvider(request);
  }

  @override
  PlaceResolutionProvider getProviderOverride(
    covariant PlaceResolutionProvider provider,
  ) {
    return call(provider.request);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'placeResolutionProvider';
}

/// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
///
/// Copied from [placeResolution].
class PlaceResolutionProvider
    extends AutoDisposeFutureProvider<PlaceResolution> {
  /// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
  ///
  /// Copied from [placeResolution].
  PlaceResolutionProvider(ResolveRequest request)
    : this._internal(
        (ref) => placeResolution(ref as PlaceResolutionRef, request),
        from: placeResolutionProvider,
        name: r'placeResolutionProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$placeResolutionHash,
        dependencies: PlaceResolutionFamily._dependencies,
        allTransitiveDependencies:
            PlaceResolutionFamily._allTransitiveDependencies,
        request: request,
      );

  PlaceResolutionProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.request,
  }) : super.internal();

  final ResolveRequest request;

  @override
  Override overrideWith(
    FutureOr<PlaceResolution> Function(PlaceResolutionRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: PlaceResolutionProvider._internal(
        (ref) => create(ref as PlaceResolutionRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        request: request,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<PlaceResolution> createElement() {
    return _PlaceResolutionProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is PlaceResolutionProvider && other.request == request;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, request.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin PlaceResolutionRef on AutoDisposeFutureProviderRef<PlaceResolution> {
  /// The parameter `request` of this provider.
  ResolveRequest get request;
}

class _PlaceResolutionProviderElement
    extends AutoDisposeFutureProviderElement<PlaceResolution>
    with PlaceResolutionRef {
  _PlaceResolutionProviderElement(super.provider);

  @override
  ResolveRequest get request => (origin as PlaceResolutionProvider).request;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
