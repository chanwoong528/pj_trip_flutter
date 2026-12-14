// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pods_photo.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$photoRepositoryHash() => r'1ac3113d53008c2b2bc67c3d43ff4244852c2aec';

/// See also [photoRepository].
@ProviderFor(photoRepository)
final photoRepositoryProvider = Provider<PhotoRepository>.internal(
  photoRepository,
  name: r'photoRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$photoRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PhotoRepositoryRef = ProviderRef<PhotoRepository>;
String _$photoDirectoryHash() => r'088e0fd64859f4de470db32a105eb4bcdd6f0619';

/// 사진 파일의 기준 폴더(앱 문서 폴더). 썸네일이 파일 경로를 바로 만들 수 있게 한 번만 읽는다.
///
/// Copied from [photoDirectory].
@ProviderFor(photoDirectory)
final photoDirectoryProvider = FutureProvider<Directory>.internal(
  photoDirectory,
  name: r'photoDirectoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$photoDirectoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PhotoDirectoryRef = FutureProviderRef<Directory>;
String _$dayPhotosHash() => r'356eb462622ccab8eb54166cbe22d2c2f363ee25';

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

/// 일차의 확정 사진(표시 순서대로).
///
/// Copied from [dayPhotos].
@ProviderFor(dayPhotos)
const dayPhotosProvider = DayPhotosFamily();

/// 일차의 확정 사진(표시 순서대로).
///
/// Copied from [dayPhotos].
class DayPhotosFamily extends Family<AsyncValue<List<ModelPhoto>>> {
  /// 일차의 확정 사진(표시 순서대로).
  ///
  /// Copied from [dayPhotos].
  const DayPhotosFamily();

  /// 일차의 확정 사진(표시 순서대로).
  ///
  /// Copied from [dayPhotos].
  DayPhotosProvider call(int tripId) {
    return DayPhotosProvider(tripId);
  }

  @override
  DayPhotosProvider getProviderOverride(covariant DayPhotosProvider provider) {
    return call(provider.tripId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'dayPhotosProvider';
}

/// 일차의 확정 사진(표시 순서대로).
///
/// Copied from [dayPhotos].
class DayPhotosProvider extends AutoDisposeFutureProvider<List<ModelPhoto>> {
  /// 일차의 확정 사진(표시 순서대로).
  ///
  /// Copied from [dayPhotos].
  DayPhotosProvider(int tripId)
    : this._internal(
        (ref) => dayPhotos(ref as DayPhotosRef, tripId),
        from: dayPhotosProvider,
        name: r'dayPhotosProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$dayPhotosHash,
        dependencies: DayPhotosFamily._dependencies,
        allTransitiveDependencies: DayPhotosFamily._allTransitiveDependencies,
        tripId: tripId,
      );

  DayPhotosProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.tripId,
  }) : super.internal();

  final int tripId;

  @override
  Override overrideWith(
    FutureOr<List<ModelPhoto>> Function(DayPhotosRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: DayPhotosProvider._internal(
        (ref) => create(ref as DayPhotosRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        tripId: tripId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<ModelPhoto>> createElement() {
    return _DayPhotosProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is DayPhotosProvider && other.tripId == tripId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, tripId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin DayPhotosRef on AutoDisposeFutureProviderRef<List<ModelPhoto>> {
  /// The parameter `tripId` of this provider.
  int get tripId;
}

class _DayPhotosProviderElement
    extends AutoDisposeFutureProviderElement<List<ModelPhoto>>
    with DayPhotosRef {
  _DayPhotosProviderElement(super.provider);

  @override
  int get tripId => (origin as DayPhotosProvider).tripId;
}

String _$dayPhotoDraftsHash() => r'6898b469e251057514bda3274e26f08ee97b9d53';

/// 일차의 고르는 중인 초안.
///
/// Copied from [dayPhotoDrafts].
@ProviderFor(dayPhotoDrafts)
const dayPhotoDraftsProvider = DayPhotoDraftsFamily();

/// 일차의 고르는 중인 초안.
///
/// Copied from [dayPhotoDrafts].
class DayPhotoDraftsFamily extends Family<AsyncValue<List<ModelPhotoDraft>>> {
  /// 일차의 고르는 중인 초안.
  ///
  /// Copied from [dayPhotoDrafts].
  const DayPhotoDraftsFamily();

  /// 일차의 고르는 중인 초안.
  ///
  /// Copied from [dayPhotoDrafts].
  DayPhotoDraftsProvider call(int tripId) {
    return DayPhotoDraftsProvider(tripId);
  }

  @override
  DayPhotoDraftsProvider getProviderOverride(
    covariant DayPhotoDraftsProvider provider,
  ) {
    return call(provider.tripId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'dayPhotoDraftsProvider';
}

/// 일차의 고르는 중인 초안.
///
/// Copied from [dayPhotoDrafts].
class DayPhotoDraftsProvider
    extends AutoDisposeFutureProvider<List<ModelPhotoDraft>> {
  /// 일차의 고르는 중인 초안.
  ///
  /// Copied from [dayPhotoDrafts].
  DayPhotoDraftsProvider(int tripId)
    : this._internal(
        (ref) => dayPhotoDrafts(ref as DayPhotoDraftsRef, tripId),
        from: dayPhotoDraftsProvider,
        name: r'dayPhotoDraftsProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$dayPhotoDraftsHash,
        dependencies: DayPhotoDraftsFamily._dependencies,
        allTransitiveDependencies:
            DayPhotoDraftsFamily._allTransitiveDependencies,
        tripId: tripId,
      );

  DayPhotoDraftsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.tripId,
  }) : super.internal();

  final int tripId;

  @override
  Override overrideWith(
    FutureOr<List<ModelPhotoDraft>> Function(DayPhotoDraftsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: DayPhotoDraftsProvider._internal(
        (ref) => create(ref as DayPhotoDraftsRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        tripId: tripId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<ModelPhotoDraft>> createElement() {
    return _DayPhotoDraftsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is DayPhotoDraftsProvider && other.tripId == tripId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, tripId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin DayPhotoDraftsRef on AutoDisposeFutureProviderRef<List<ModelPhotoDraft>> {
  /// The parameter `tripId` of this provider.
  int get tripId;
}

class _DayPhotoDraftsProviderElement
    extends AutoDisposeFutureProviderElement<List<ModelPhotoDraft>>
    with DayPhotoDraftsRef {
  _DayPhotoDraftsProviderElement(super.provider);

  @override
  int get tripId => (origin as DayPhotoDraftsProvider).tripId;
}

String _$dayUnsavedPhotosHash() => r'ff3088621a1c91c5de8091ac46b1713d18719712';

/// 일차의 사진첩에 없는 원본.
///
/// Copied from [dayUnsavedPhotos].
@ProviderFor(dayUnsavedPhotos)
const dayUnsavedPhotosProvider = DayUnsavedPhotosFamily();

/// 일차의 사진첩에 없는 원본.
///
/// Copied from [dayUnsavedPhotos].
class DayUnsavedPhotosFamily extends Family<AsyncValue<List<ModelPhotoDraft>>> {
  /// 일차의 사진첩에 없는 원본.
  ///
  /// Copied from [dayUnsavedPhotos].
  const DayUnsavedPhotosFamily();

  /// 일차의 사진첩에 없는 원본.
  ///
  /// Copied from [dayUnsavedPhotos].
  DayUnsavedPhotosProvider call(int tripId) {
    return DayUnsavedPhotosProvider(tripId);
  }

  @override
  DayUnsavedPhotosProvider getProviderOverride(
    covariant DayUnsavedPhotosProvider provider,
  ) {
    return call(provider.tripId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'dayUnsavedPhotosProvider';
}

/// 일차의 사진첩에 없는 원본.
///
/// Copied from [dayUnsavedPhotos].
class DayUnsavedPhotosProvider
    extends AutoDisposeFutureProvider<List<ModelPhotoDraft>> {
  /// 일차의 사진첩에 없는 원본.
  ///
  /// Copied from [dayUnsavedPhotos].
  DayUnsavedPhotosProvider(int tripId)
    : this._internal(
        (ref) => dayUnsavedPhotos(ref as DayUnsavedPhotosRef, tripId),
        from: dayUnsavedPhotosProvider,
        name: r'dayUnsavedPhotosProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$dayUnsavedPhotosHash,
        dependencies: DayUnsavedPhotosFamily._dependencies,
        allTransitiveDependencies:
            DayUnsavedPhotosFamily._allTransitiveDependencies,
        tripId: tripId,
      );

  DayUnsavedPhotosProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.tripId,
  }) : super.internal();

  final int tripId;

  @override
  Override overrideWith(
    FutureOr<List<ModelPhotoDraft>> Function(DayUnsavedPhotosRef provider)
    create,
  ) {
    return ProviderOverride(
      origin: this,
      override: DayUnsavedPhotosProvider._internal(
        (ref) => create(ref as DayUnsavedPhotosRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        tripId: tripId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<ModelPhotoDraft>> createElement() {
    return _DayUnsavedPhotosProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is DayUnsavedPhotosProvider && other.tripId == tripId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, tripId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin DayUnsavedPhotosRef
    on AutoDisposeFutureProviderRef<List<ModelPhotoDraft>> {
  /// The parameter `tripId` of this provider.
  int get tripId;
}

class _DayUnsavedPhotosProviderElement
    extends AutoDisposeFutureProviderElement<List<ModelPhotoDraft>>
    with DayUnsavedPhotosRef {
  _DayUnsavedPhotosProviderElement(super.provider);

  @override
  int get tripId => (origin as DayUnsavedPhotosProvider).tripId;
}

String _$photoUsageHash() => r'b0dcde9f257022da5131ba31351dd3b95307ef64';

/// 데이터 화면의 "앱에 저장된 사진 N장 · 32MB".
///
/// Copied from [photoUsage].
@ProviderFor(photoUsage)
final photoUsageProvider = AutoDisposeFutureProvider<PhotoUsage>.internal(
  photoUsage,
  name: r'photoUsageProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$photoUsageHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PhotoUsageRef = AutoDisposeFutureProviderRef<PhotoUsage>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
