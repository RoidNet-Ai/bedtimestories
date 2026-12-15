import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import 'ads.dart';
import 'ads_ids.dart';

/// One anchored adaptive banner, at the bottom of a screen.
///
/// It is absent, not blank, whenever any of these is true: the unit id is not
/// usable, the SDK is not ready, the ad has not loaded, or the pro entitlement
/// is active. A buyer never sees a banner, and an unconfigured build never
/// shows an empty box where one would be.
class AdsBannerBar extends ConsumerStatefulWidget {
  const AdsBannerBar({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<AdsBannerBar> createState() => _AdsBannerBarState();
}

class _AdsBannerBarState extends ConsumerState<AdsBannerBar> {
  BannerAd? _ad;
  bool _loading = false;
  bool _pro = false;

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  void _dropAd() {
    _ad?.dispose();
    _ad = null;
    _loading = false;
  }

  Future<void> _load() async {
    if (_loading || _ad != null || _pro) return;
    if (!AdsIds.usable(widget.unitId)) return;
    if (!ref.read(adsProvider).ready) return;
    _loading = true;
    final width = MediaQuery.sizeOf(context).width.truncate();
    AdSize size;
    try {
      size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
            width,
          ) ??
          AdSize.banner;
    } catch (_) {
      size = AdSize.banner;
    }
    if (!mounted || _pro) {
      _loading = false;
      return;
    }
    late final BannerAd ad;
    ad = BannerAd(
      adUnitId: widget.unitId,
      size: size,
      request: const AdRequest(nonPersonalizedAds: true),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _ad = ad);
        },
        onAdFailedToLoad: (loaded, _) {
          loaded.dispose();
          _loading = false;
        },
      ),
    );
    await ad.load();
  }

  @override
  Widget build(BuildContext context) {
    final ads = ref.watch(adsProvider);
    final billing = ref.watch(billingProvider);
    _pro = billing.pro;

    ref.listen<AdsState>(adsProvider, (_, next) {
      if (next.ready) _schedule();
    });
    ref.listen<BillingState>(billingProvider, (_, next) {
      if (next.pro && _ad != null) {
        _dropAd();
        if (mounted) setState(() {});
      }
    });

    if (_pro || !ads.ready || !AdsIds.usable(widget.unitId)) {
      return const SizedBox.shrink();
    }
    if (_ad == null) {
      _schedule();
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: SizedBox(
        width: _ad!.size.width.toDouble(),
        height: _ad!.size.height.toDouble(),
        child: AdWidget(ad: _ad!),
      ),
    );
  }

  void _schedule() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }
}
