// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../usage.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(usageRecorder)
final usageRecorderProvider = UsageRecorderProvider._();

final class UsageRecorderProvider
    extends $FunctionalProvider<UsageRecorder, UsageRecorder, UsageRecorder>
    with $Provider<UsageRecorder> {
  UsageRecorderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageRecorderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageRecorderHash();

  @$internal
  @override
  $ProviderElement<UsageRecorder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UsageRecorder create(Ref ref) {
    return usageRecorder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UsageRecorder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UsageRecorder>(value),
    );
  }
}

String _$usageRecorderHash() => r'0fbc93a73ce29df59f2ca9a0aab291eb8ab3247a';

@ProviderFor(usageAppLabel)
final usageAppLabelProvider = UsageAppLabelFamily._();

final class UsageAppLabelProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  UsageAppLabelProvider._({
    required UsageAppLabelFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'usageAppLabelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageAppLabelHash();

  @override
  String toString() {
    return r'usageAppLabelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    final argument = this.argument as String;
    return usageAppLabel(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageAppLabelProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageAppLabelHash() => r'678f22877fa2e8efd2c365861804d8c356d75486';

final class UsageAppLabelFamily extends $Family
    with $FunctionalFamilyOverride<String?, String> {
  UsageAppLabelFamily._()
    : super(
        retry: null,
        name: r'usageAppLabelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageAppLabelProvider call(String name) =>
      UsageAppLabelProvider._(argument: name, from: this);

  @override
  String toString() => r'usageAppLabelProvider';
}

@ProviderFor(usageBars)
final usageBarsProvider = UsageBarsFamily._();

final class UsageBarsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageSum>>,
          List<UsageSum>,
          Stream<List<UsageSum>>
        >
    with $FutureModifier<List<UsageSum>>, $StreamProvider<List<UsageSum>> {
  UsageBarsProvider._({
    required UsageBarsFamily super.from,
    required UsageRange super.argument,
  }) : super(
         retry: null,
         name: r'usageBarsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageBarsHash();

  @override
  String toString() {
    return r'usageBarsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageSum>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageSum>> create(Ref ref) {
    final argument = this.argument as UsageRange;
    return usageBars(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageBarsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageBarsHash() => r'819839d369aecbca4d1e6d4c884314f11b20297f';

final class UsageBarsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<UsageSum>>, UsageRange> {
  UsageBarsFamily._()
    : super(
        retry: null,
        name: r'usageBarsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageBarsProvider call(UsageRange range) =>
      UsageBarsProvider._(argument: range, from: this);

  @override
  String toString() => r'usageBarsProvider';
}

@ProviderFor(usageTop)
final usageTopProvider = UsageTopFamily._();

final class UsageTopProvider
    extends
        $FunctionalProvider<AsyncValue<UsageTop>, UsageTop, Stream<UsageTop>>
    with $FutureModifier<UsageTop>, $StreamProvider<UsageTop> {
  UsageTopProvider._({
    required UsageTopFamily super.from,
    required (UsageDimension, int, int) super.argument,
  }) : super(
         retry: null,
         name: r'usageTopProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageTopHash();

  @override
  String toString() {
    return r'usageTopProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<UsageTop> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<UsageTop> create(Ref ref) {
    final argument = this.argument as (UsageDimension, int, int);
    return usageTop(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageTopProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageTopHash() => r'18d3f5158da1a33651c8123bb00fc5425bba7799';

final class UsageTopFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<UsageTop>,
          (UsageDimension, int, int)
        > {
  UsageTopFamily._()
    : super(
        retry: null,
        name: r'usageTopProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageTopProvider call(UsageDimension dimension, int from, int to) =>
      UsageTopProvider._(argument: (dimension, from, to), from: this);

  @override
  String toString() => r'usageTopProvider';
}

@ProviderFor(usageDetail)
final usageDetailProvider = UsageDetailFamily._();

final class UsageDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<UsageDetail>,
          UsageDetail,
          Stream<UsageDetail>
        >
    with $FutureModifier<UsageDetail>, $StreamProvider<UsageDetail> {
  UsageDetailProvider._({
    required UsageDetailFamily super.from,
    required (UsageItem, UsageRange) super.argument,
  }) : super(
         retry: null,
         name: r'usageDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageDetailHash();

  @override
  String toString() {
    return r'usageDetailProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<UsageDetail> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<UsageDetail> create(Ref ref) {
    final argument = this.argument as (UsageItem, UsageRange);
    return usageDetail(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageDetailHash() => r'368929268c7bfc3ae0fd0351017d9b714eebfd3c';

final class UsageDetailFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<UsageDetail>,
          (UsageItem, UsageRange)
        > {
  UsageDetailFamily._()
    : super(
        retry: null,
        name: r'usageDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageDetailProvider call(UsageItem item, UsageRange range) =>
      UsageDetailProvider._(argument: (item, range), from: this);

  @override
  String toString() => r'usageDetailProvider';
}

@ProviderFor(usageTotal)
final usageTotalProvider = UsageTotalFamily._();

final class UsageTotalProvider
    extends
        $FunctionalProvider<AsyncValue<UsageSum>, UsageSum, Stream<UsageSum>>
    with $FutureModifier<UsageSum>, $StreamProvider<UsageSum> {
  UsageTotalProvider._({
    required UsageTotalFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: null,
         name: r'usageTotalProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageTotalHash();

  @override
  String toString() {
    return r'usageTotalProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<UsageSum> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<UsageSum> create(Ref ref) {
    final argument = this.argument as (int, int);
    return usageTotal(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is UsageTotalProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageTotalHash() => r'ae1c28f898fa75c45cb5d0242ffbab8a2007f28c';

final class UsageTotalFamily extends $Family
    with $FunctionalFamilyOverride<Stream<UsageSum>, (int, int)> {
  UsageTotalFamily._()
    : super(
        retry: null,
        name: r'usageTotalProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageTotalProvider call(int from, int to) =>
      UsageTotalProvider._(argument: (from, to), from: this);

  @override
  String toString() => r'usageTotalProvider';
}

@ProviderFor(usageToday)
final usageTodayProvider = UsageTodayProvider._();

final class UsageTodayProvider
    extends
        $FunctionalProvider<AsyncValue<UsageSum>, UsageSum, Stream<UsageSum>>
    with $FutureModifier<UsageSum>, $StreamProvider<UsageSum> {
  UsageTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageTodayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageTodayHash();

  @$internal
  @override
  $StreamProviderElement<UsageSum> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<UsageSum> create(Ref ref) {
    return usageToday(ref);
  }
}

String _$usageTodayHash() => r'1294906b83f4248d2d76cb1a1dc8dd57d9ee21ea';

@ProviderFor(usageAll)
final usageAllProvider = UsageAllFamily._();

final class UsageAllProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UsageRank>>,
          List<UsageRank>,
          Stream<List<UsageRank>>
        >
    with $FutureModifier<List<UsageRank>>, $StreamProvider<List<UsageRank>> {
  UsageAllProvider._({
    required UsageAllFamily super.from,
    required (UsageDimension, int, int, {UsageItem? within, String query})
    super.argument,
  }) : super(
         retry: null,
         name: r'usageAllProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$usageAllHash();

  @override
  String toString() {
    return r'usageAllProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<UsageRank>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<UsageRank>> create(Ref ref) {
    final argument =
        this.argument
            as (UsageDimension, int, int, {UsageItem? within, String query});
    return usageAll(
      ref,
      argument.$1,
      argument.$2,
      argument.$3,
      within: argument.within,
      query: argument.query,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UsageAllProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$usageAllHash() => r'34f518a931a9946e929f9612f4021fc9dee5dc7b';

final class UsageAllFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<UsageRank>>,
          (UsageDimension, int, int, {UsageItem? within, String query})
        > {
  UsageAllFamily._()
    : super(
        retry: null,
        name: r'usageAllProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  UsageAllProvider call(
    UsageDimension dimension,
    int from,
    int to, {
    UsageItem? within,
    String query = '',
  }) => UsageAllProvider._(
    argument: (dimension, from, to, within: within, query: query),
    from: this,
  );

  @override
  String toString() => r'usageAllProvider';
}

@ProviderFor(usageRecorded)
final usageRecordedProvider = UsageRecordedProvider._();

final class UsageRecordedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  UsageRecordedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usageRecordedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usageRecordedHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return usageRecorded(ref);
  }
}

String _$usageRecordedHash() => r'3296ad19de461b2c4fdabab21a063b66a258f3c9';
