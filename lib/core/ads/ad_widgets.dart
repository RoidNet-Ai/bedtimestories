import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import '../l10n/strings.dart';
import 'ads.dart';
import 'ads_ids.dart';

/// Banner that sits directly above the bottom navigation bar (never under or
/// behind it). Collapses to nothing when Pro, when ads are off, or on no-fill,
/// so it never leaves a blank strip or covers a button.
class BannerAdWidget extends ConsumerStatefulWidget {
  const BannerAdWidget({super.key});

  @override
  ConsumerState<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends ConsumerState<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _loading = false;

  void _maybeLoad(bool ready, bool pro) {
    if (!ready || pro || _loaded || _loading) return;
    _loading = true;
    _ad = BannerAd(
      adUnitId: AdsIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
          _loading = false;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(billingProvider).pro;
    final ready = ref.watch(adsProvider).ready;
    if (pro) return const SizedBox.shrink();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _maybeLoad(ready, pro));
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}

/// Native ad inside the story list, clearly labelled as an ad. Collapses on
/// Pro / no-fill so the grid never shows an empty hole.
class NativeAdWidget extends ConsumerStatefulWidget {
  const NativeAdWidget({super.key});

  @override
  ConsumerState<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends ConsumerState<NativeAdWidget> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _loading = false;

  void _maybeLoad(bool ready, bool pro) {
    if (!ready || pro || _loaded || _loading) return;
    _loading = true;
    _ad = NativeAd(
      adUnitId: AdsIds.native,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
          _loading = false;
        },
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.medium,
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(billingProvider).pro;
    final ready = ref.watch(adsProvider).ready;
    if (pro) return const SizedBox.shrink();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _maybeLoad(ready, pro));
    if (!_loaded || _ad == null) {
      // Reserve the slot only while a load is in flight is worse than a hole;
      // render nothing until the ad is real.
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            context.tr('adLabel'),
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(child: AdWidget(ad: _ad!)),
      ],
    );
  }
}
