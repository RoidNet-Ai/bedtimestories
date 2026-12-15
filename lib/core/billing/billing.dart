import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../models/story.dart';
import '../state/app_state.dart';

/// RevenueCat public SDK keys are passed at build time, for example
/// `--dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx`.
///
/// Fail-closed (owner rule): without a key, or when RevenueCat init fails,
/// free stories stay open and paid stories stay locked for everyone except a
/// cached Pro entitlement. Billing failure never unlocks the bank.
class BillingConfig {
  BillingConfig._();

  static const String androidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String iosKey = String.fromEnvironment('RC_IOS_KEY');

  /// Entitlement identifier configured in RevenueCat.
  static const String entitlement = 'pro';

  /// Offering identifier of the one-time welcome offer (discount products).
  static const String welcomeOffering = 'welcome';

  static String get apiKey {
    if (kIsWeb) return '';
    return defaultTargetPlatform == TargetPlatform.iOS ? iosKey : androidKey;
  }

  // Store product ids follow com.roidnet.bedtimestories.<product>, the same
  // pattern as ekpssprep/securityplusprep. Prices always come from the store.
  static const String weekly = 'com.roidnet.bedtimestories.pro_weekly';
  static const String monthly = 'com.roidnet.bedtimestories.pro_monthly';
  static const String yearly = 'com.roidnet.bedtimestories.pro_yearly';
  static const String yearlyDiscount =
      'com.roidnet.bedtimestories.pro_yearly_discount';
  static const String lifetime = 'com.roidnet.bedtimestories.pro_lifetime';
  static const String lifetimeDiscount =
      'com.roidnet.bedtimestories.pro_lifetime_discount';

  /// The first paywall: regular products only, lifetime first. The discount
  /// products never appear here; they are the offer shown when this paywall
  /// is closed (owner rule, 2026-12-15).
  static const List<String> regularKinds = [
    lifetime,
    yearly,
    monthly,
    weekly,
  ];

  /// The discount offer shown immediately after the first paywall closes:
  /// discounted lifetime first, then discounted yearly.
  static const List<String> discountKinds = [
    lifetimeDiscount,
    yearlyDiscount,
  ];

  /// All six products.
  static const List<String> kinds = [...regularKinds, ...discountKinds];

  static bool isSubscription(String productId) =>
      !kindOf(productId).contains('lifetime');

  /// The short kind of a store identifier: strips the bundle prefix and any
  /// Play base-plan suffix (`id:base-plan`).
  static String kindOf(String identifier) {
    var id = identifier.split(':').first;
    const prefix = 'com.roidnet.bedtimestories.';
    if (id.startsWith(prefix)) id = id.substring(prefix.length);
    // Play rejects the long yearly-discount subscription id as malformed,
    // so Play carries pro_yrdisc while Apple carries pro_yearly_discount.
    if (id == 'pro_yrdisc') return 'pro_yearly_discount';
    return id;
  }

  /// Known packages from the current and welcome offerings, deduped and in
  /// display order. With [discount] false only the regular products are
  /// returned; with it true only the two discount products. Unknown products
  /// are never shown.
  static List<Package> packages(
    Offering? current,
    Offering? welcome, {
    bool discount = false,
  }) {
    final wanted = discount ? discountKinds : regularKinds;
    final byKind = <String, Package>{};
    for (final offering in [current, welcome]) {
      for (final package in offering?.availablePackages ?? const <Package>[]) {
        final kind = kindOf(package.storeProduct.identifier);
        if (wanted.any((k) => kindOf(k) == kind)) {
          byKind.putIfAbsent(kind, () => package);
        }
      }
    }
    return [
      for (final kind in wanted)
        if (byKind[kindOf(kind)] != null) byKind[kindOf(kind)]!,
    ];
  }
}

class BillingState {
  const BillingState({
    this.configured = false,
    this.pro = false,
    this.current,
    this.welcome,
    this.loading = false,
    this.error,
    this.rewardedIds = const <String>{},
  });

  final bool configured;
  final bool pro;
  final Offering? current;
  final Offering? welcome;
  final bool loading;
  final String? error;

  /// Stories unlocked one at a time by a rewarded ad (parental-gated).
  final Set<String> rewardedIds;

  /// True when free-tier limits and paywalls apply. Fail-closed: this does
  /// not depend on [configured], so a missing key or a failed init locks the
  /// paid bank instead of opening it. A cached [pro] still unlocks.
  bool get gating => !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    Offering? current,
    Offering? welcome,
    bool? loading,
    String? error,
    bool clearError = false,
    Set<String>? rewardedIds,
  }) =>
      BillingState(
        configured: configured ?? this.configured,
        pro: pro ?? this.pro,
        current: current ?? this.current,
        welcome: welcome ?? this.welcome,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        rewardedIds: rewardedIds ?? this.rewardedIds,
      );
}

class BillingNotifier extends Notifier<BillingState> {
  static const _proKey = 'pro_cached';
  static const _rewardedKey = 'rewarded_story_ids';

  @override
  BillingState build() {
    final prefs = ref.watch(prefsProvider);
    Future.microtask(_init);
    return BillingState(
      pro: prefs.getBool(_proKey) ?? false,
      rewardedIds: (prefs.getStringList(_rewardedKey) ?? const []).toSet(),
    );
  }

  Future<void> _init() async {
    final key = BillingConfig.apiKey;
    if (key.isEmpty) return; // fail-closed: paid stays locked, free open
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      state = state.copyWith(configured: true);
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
      await refreshOfferings();
    } catch (_) {
      // Keep the cached entitlement; never clear pro on a failure.
      state = state.copyWith(error: 'init');
    }
  }

  /// One RevenueCat entitlement covers subscriptions and lifetime.
  void _apply(CustomerInfo info) {
    final pro = info.entitlements.active.containsKey(BillingConfig.entitlement);
    ref.read(prefsProvider).setBool(_proKey, pro);
    state = state.copyWith(pro: pro);
  }

  /// A rewarded ad unlocks exactly one story, for good on this device.
  Future<void> unlockWithReward(String storyId) async {
    final next = {...state.rewardedIds, storyId};
    state = state.copyWith(rewardedIds: next);
    await ref.read(prefsProvider).setStringList(_rewardedKey, next.toList());
  }

  Future<void> refreshOfferings() async {
    if (!state.configured) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final offerings = await Purchases.getOfferings();
      state = state.copyWith(
        current: offerings.current,
        welcome: offerings.all[BillingConfig.welcomeOffering],
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false, error: 'offerings');
    }
  }

  /// Returns true when the purchase unlocked pro.
  Future<bool> buy(Package package) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _apply(result.customerInfo);
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      state = state.copyWith(
        loading: false,
        error: code == PurchasesErrorCode.purchaseCancelledError
            ? null
            : 'purchase',
      );
      return false;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      _apply(await Purchases.restorePurchases());
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

final billingProvider =
    NotifierProvider<BillingNotifier, BillingState>(BillingNotifier.new);

/// True when this story needs Pro (or a rewarded unlock) before it can be
/// read or heard. Free stories are free forever; paid stories are locked for
/// non-subscribers even when billing is unconfigured or failed to init.
bool storyLocked(BillingState billing, Story story) =>
    !story.free && !billing.pro && !billing.rewardedIds.contains(story.id);
