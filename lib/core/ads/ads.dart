import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';

enum AdsStatus {
  /// Nothing has happened yet.
  starting,

  /// Consent is settled and the SDK is initialised; ads may load.
  ready,

  /// Ads stay off. `reason` says why, for the log and for a test.
  off,
}

class AdsState {
  const AdsState({this.status = AdsStatus.starting, this.reason = ''});

  final AdsStatus status;
  final String reason;

  bool get ready => status == AdsStatus.ready;
}

/// Starts Google Mobile Ads and owns the two full-screen formats.
///
/// The app is for parents/general audience, not a kids app (owner decision
/// 2026-12-15 evening): no child-directed treatment, no under-age consent
/// tag, no G cap. UMP consent still runs before the SDK initialises, and a
/// failure at any step leaves ads off rather than half-initialised.
///
/// Interstitials show only at natural breaks (after a story ends, on the way
/// back to the list — never during reading) with a frequency cap. App-open
/// shows on return from background, never on first launch. Pro removes all
/// formats: every show path checks it.
class AdsController extends Notifier<AdsState> {
  bool _started = false;
  InterstitialAd? _interstitial;
  AppOpenAd? _appOpen;
  bool _showingFullScreen = false;
  DateTime? _lastInterstitialAt;
  DateTime? _lastAppOpenAt;

  /// Minimum gap between interstitials, so finishing stories back to back
  /// never turns into an ad wall.
  static const Duration interstitialGap = Duration(minutes: 2);
  static const Duration appOpenGap = Duration(minutes: 2);

  @override
  AdsState build() => const AdsState();

  Future<void> ensureStarted() async {
    if (_started) return;
    _started = true;
    await _start();
  }

  Future<void> _start() async {
    if (!AdsIds.anyUsable) {
      state = const AdsState(status: AdsStatus.off, reason: 'no-unit-ids');
      return;
    }

    final consent = ConsentInformation.instance;
    final settled = Completer<void>();
    try {
      consent.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((_) async {});
          } catch (_) {
            // A form that cannot load is not a reason to block ads forever:
            // canRequestAds() below is the real gate.
          }
          if (!settled.isCompleted) settled.complete();
        },
        (FormError _) {
          if (!settled.isCompleted) settled.complete();
        },
      );
    } catch (_) {
      state = const AdsState(status: AdsStatus.off, reason: 'consent-failed');
      return;
    }
    await settled.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {},
    );

    if (!await consent.canRequestAds()) {
      state = const AdsState(status: AdsStatus.off, reason: 'no-consent');
      return;
    }

    try {
      await MobileAds.instance.initialize();
    } catch (_) {
      state = const AdsState(status: AdsStatus.off, reason: 'init-failed');
      return;
    }

    state = const AdsState(status: AdsStatus.ready);
    _loadInterstitial();
    _loadAppOpen();
  }

  void _loadInterstitial() {
    if (!state.ready || _interstitial != null) return;
    InterstitialAd.load(
      adUnitId: AdsIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  void _loadAppOpen() {
    if (!state.ready || _appOpen != null) return;
    AppOpenAd.load(
      adUnitId: AdsIds.appOpen,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpen = ad,
        onAdFailedToLoad: (_) => _appOpen = null,
      ),
    );
  }

  bool _gapPassed(DateTime? last, Duration gap) =>
      last == null || DateTime.now().difference(last) >= gap;

  /// Shows the interstitial if one is loaded, the cap allows it and the user
  /// is not Pro. Returns true when an ad actually showed; callers navigate
  /// either way after it closes.
  Future<bool> maybeShowInterstitial({required bool pro}) async {
    if (pro || !state.ready || _showingFullScreen) return false;
    if (!_gapPassed(_lastInterstitialAt, interstitialGap)) return false;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return false;
    }
    _interstitial = null;
    _showingFullScreen = true;
    _lastInterstitialAt = DateTime.now();
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showingFullScreen = false;
        _loadInterstitial();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _showingFullScreen = false;
        _loadInterstitial();
        if (!done.isCompleted) done.complete();
      },
    );
    await ad.show();
    await done.future;
    return true;
  }

  /// App-open on return from background. Never on first launch (the caller
  /// only invokes this after a real backgrounding), capped, Pro-free.
  Future<bool> maybeShowAppOpen({required bool pro}) async {
    if (pro || !state.ready || _showingFullScreen) return false;
    if (!_gapPassed(_lastAppOpenAt, appOpenGap)) return false;
    final ad = _appOpen;
    if (ad == null) {
      _loadAppOpen();
      return false;
    }
    _appOpen = null;
    _showingFullScreen = true;
    _lastAppOpenAt = DateTime.now();
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showingFullScreen = false;
        _loadAppOpen();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _showingFullScreen = false;
        _loadAppOpen();
        if (!done.isCompleted) done.complete();
      },
    );
    await ad.show();
    await done.future;
    return true;
  }
}

final adsProvider = NotifierProvider<AdsController, AdsState>(
  AdsController.new,
);
