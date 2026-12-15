import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';

enum AdsStatus {
  /// Nothing has happened yet.
  starting,

  /// Consent is settled and the SDK is initialised; banners may load.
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

/// Starts Google Mobile Ads for this app.
///
/// Order matters and is fixed here: the child-directed request configuration
/// goes in first, then the UMP consent flow is awaited, and only then is
/// MobileAds initialised. A failure at any step leaves ads off, so the app is
/// never left half-initialised and never shows an ad before consent.
///
/// The app is child-directed, so every request is tagged for child-directed
/// treatment and for under-age-of-consent, the content rating is capped at G,
/// and each request asks for non-personalised ads.
class AdsController extends Notifier<AdsState> {
  @override
  AdsState build() {
    Future.microtask(_start);
    return const AdsState();
  }

  Future<void> _start() async {
    if (!AdsIds.anyUsable) {
      state = const AdsState(status: AdsStatus.off, reason: 'no-unit-ids');
      return;
    }

    MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
        maxAdContentRating: MaxAdContentRating.g,
      ),
    );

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
  }
}

final adsProvider = NotifierProvider<AdsController, AdsState>(
  AdsController.new,
);
