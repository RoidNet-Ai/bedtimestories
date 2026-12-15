import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import '../l10n/strings.dart';
import '../widgets/parental_gate.dart';
import 'ads.dart';
import 'ads_ids.dart';

/// One rewarded ad unlocks one locked story.
///
/// Child-directed rules, all enforced here: the offer sits behind the
/// parental gate (multiply question), the request is non-personalised (the
/// SDK-wide child treatment + G cap live in ads.dart), it is only ever
/// started by a parent's tap on a locked story — never during reading — and
/// subscribers never see it. Any failure leaves the story locked.
Future<bool> showRewardedUnlock(
  BuildContext context,
  WidgetRef ref,
  String storyId,
) async {
  if (ref.read(billingProvider).pro) return true;
  if (!await parentalGate(context,
      bodyKey: 'gateBodyReward', multiply: true)) {
    return false;
  }
  if (!context.mounted) return false;
  await ref.read(adsProvider.notifier).ensureStarted();
  if (!context.mounted) return false;
  if (!ref.read(adsProvider).ready || !AdsIds.usable(AdsIds.rewarded)) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('rewardedUnavailable'))));
    return false;
  }
  final done = Completer<bool>();
  var earned = false;
  await RewardedAd.load(
    adUnitId: AdsIds.rewarded,
    request: const AdRequest(nonPersonalizedAds: true),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) {
        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            if (!done.isCompleted) done.complete(earned);
          },
          onAdFailedToShowFullScreenContent: (ad, _) {
            ad.dispose();
            if (!done.isCompleted) done.complete(false);
          },
        );
        ad.show(onUserEarnedReward: (_, _) async {
          earned = true;
          await ref.read(billingProvider.notifier).unlockWithReward(storyId);
        });
      },
      onAdFailedToLoad: (_) {
        if (!done.isCompleted) done.complete(false);
      },
    ),
  );
  final ok = await done.future;
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('rewardedUnavailable'))));
  }
  return ok;
}
