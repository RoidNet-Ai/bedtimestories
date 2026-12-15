// Fail-closed gating, unit level: every billing failure mode keeps paid
// stories locked and free stories open; a cached entitlement and a rewarded
// unlock open exactly what they should.
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:flutter_test/flutter_test.dart';

Story _story(String id, {bool free = false}) => Story(
      id: id,
      writingTargetMinutes: 5,
      titleAr: 'حكاية',
      titleEn: 'Story',
      pages: const ['صفحة'],
      promptsAr: const [],
      promptsEn: const [],
      free: free,
    );

void main() {
  final paid = _story('s99');
  final free = _story('s01', free: true);

  test('no key / unconfigured: paid locked, free open', () {
    const billing = BillingState();
    expect(billing.gating, isTrue);
    expect(storyLocked(billing, paid), isTrue);
    expect(storyLocked(billing, free), isFalse);
  });

  test('init failure: paid locked, free open', () {
    const billing = BillingState(error: 'init');
    expect(storyLocked(billing, paid), isTrue);
    expect(storyLocked(billing, free), isFalse);
  });

  test('configured non-subscriber: paid locked', () {
    const billing = BillingState(configured: true);
    expect(storyLocked(billing, paid), isTrue);
  });

  test('cached entitlement opens everything even unconfigured', () {
    const billing = BillingState(pro: true, error: 'init');
    expect(billing.gating, isFalse);
    expect(storyLocked(billing, paid), isFalse);
  });

  test('rewarded unlock opens exactly one story', () {
    const billing = BillingState(rewardedIds: {'s99'});
    expect(storyLocked(billing, paid), isFalse);
    expect(storyLocked(billing, _story('s98')), isTrue);
  });

  test('the six product ids follow the fleet pattern', () {
    expect(BillingConfig.kinds.length, 6);
    // First paywall: regular only. Discount offer: the two discount ids.
    expect(BillingConfig.regularKinds, [
      BillingConfig.lifetime,
      BillingConfig.yearly,
      BillingConfig.monthly,
      BillingConfig.weekly,
    ]);
    expect(BillingConfig.discountKinds, [
      BillingConfig.lifetimeDiscount,
      BillingConfig.yearlyDiscount,
    ]);
    for (final id in BillingConfig.kinds) {
      expect(id, startsWith('com.roidnet.bedtimestories.pro_'));
    }
    expect(BillingConfig.kindOf(
        'com.roidnet.bedtimestories.pro_weekly:weekly-base'), 'pro_weekly');
    expect(BillingConfig.isSubscription(BillingConfig.weekly), isTrue);
    expect(BillingConfig.isSubscription(BillingConfig.lifetime), isFalse);
  });
}
