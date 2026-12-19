import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// All five ad formats, live-verified in AdMob for this app (Android app
/// ~9249176651, iOS app ~4843027781; admob_state run 49609114899).
///
/// The app is for parents/general audience, not a kids app (owner decision
/// 2026-12-15 evening), so banner, interstitial, app-open, native and
/// rewarded all run like the rest of the fleet; Pro removes every format.
///
/// Unit ids are public (they ship in every build) and committed here like the
/// other RoidNet apps; a dart-define can override the rewarded unit. Google's
/// sample publisher is never usable, so a test id can never reach a release
/// through code (an emulator still receives test ads from real units).
class AdsIds {
  AdsIds._();

  static const String _rewardedAndroidDefine =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _rewardedIosDefine =
      String.fromEnvironment('ADMOB_REWARDED_IOS');

  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/6347681145';
  static const String iosBannerUnitId =
      'ca-app-pub-1953373847953177/1422657524';
  static const String androidInterstitialUnitId =
      'ca-app-pub-1953373847953177/3721517800';
  static const String iosInterstitialUnitId =
      'ca-app-pub-1953373847953177/5964537767';
  static const String androidAppOpenUnitId =
      'ca-app-pub-1953373847953177/8782272793';
  static const String iosAppOpenUnitId =
      'ca-app-pub-1953373847953177/5613183975';
  static const String androidNativeUnitId =
      'ca-app-pub-1953373847953177/1861641227';
  static const String iosNativeUnitId =
      'ca-app-pub-1953373847953177/8239347314';
  static const String androidRewardedUnitId =
      'ca-app-pub-1953373847953177/3180968465';
  static const String iosRewardedUnitId =
      'ca-app-pub-1953373847953177/2630304127';

  /// The one ad request every format uses.
  ///
  /// iOS carries no ATT prompt and PrivacyInfo.xcprivacy declares
  /// NSPrivacyTracking=false, matching the published App Privacy answers
  /// (Tracking: None). So every request, on both platforms, is explicitly
  /// non-personalised; a default AdRequest() would leave that to the SDK, and
  /// a personalised request beside a Tracking No form is a false declaration.
  static AdRequest get request => AdRequest(nonPersonalizedAds: true);

  static bool get _ios =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static String get banner => _ios ? iosBannerUnitId : androidBannerUnitId;
  static String get interstitial =>
      _ios ? iosInterstitialUnitId : androidInterstitialUnitId;
  static String get appOpen => _ios ? iosAppOpenUnitId : androidAppOpenUnitId;
  static String get native => _ios ? iosNativeUnitId : androidNativeUnitId;

  static String get rewarded {
    final define = _ios ? _rewardedIosDefine : _rewardedAndroidDefine;
    if (usable(define)) return define;
    return _ios ? iosRewardedUnitId : androidRewardedUnitId;
  }

  /// Every committed unit, for the guard test.
  static const List<String> allUnitIds = [
    androidBannerUnitId,
    iosBannerUnitId,
    androidInterstitialUnitId,
    iosInterstitialUnitId,
    androidAppOpenUnitId,
    iosAppOpenUnitId,
    androidNativeUnitId,
    iosNativeUnitId,
    androidRewardedUnitId,
    iosRewardedUnitId,
  ];

  /// Google's sample publisher. Its units serve test ads and earn nothing, so
  /// they are treated exactly like an empty id.
  static const String samplePublisher = 'ca-app-pub-3940256099942544';

  static bool usable(String id) {
    final value = id.trim();
    if (value.isEmpty) return false;
    if (value.startsWith(samplePublisher)) return false;
    final upper = value.toUpperCase();
    if (upper.contains('PLACEHOLDER') ||
        upper.contains('XXXX') ||
        upper.contains('YOUR_') ||
        upper.contains('TODO')) {
      return false;
    }
    final parts = value.split('/');
    if (parts.length != 2) return false;
    if (!parts[0].startsWith('ca-app-pub-')) return false;
    if (!RegExp(r'^\d{6,}$').hasMatch(parts[1])) return false;
    return true;
  }

  static bool get anyUsable => usable(rewarded);
}
