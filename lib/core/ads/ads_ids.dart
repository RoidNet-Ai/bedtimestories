import 'package:flutter/foundation.dart';

/// The one ad this app shows: a rewarded ad a parent chooses, behind the
/// parental gate, to unlock one locked story. There is deliberately no
/// banner/interstitial/app-open ad: home and the library are screens a child
/// looks at, so nothing advertising-shaped lives on them.
///
/// Unit ids are public (they ship in every build) and committed here like the
/// other RoidNet apps; a dart-define can override them. Google's sample
/// publisher is never usable, so a test id can never reach a release.
class AdsIds {
  AdsIds._();

  static const String _rewardedAndroidDefine =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _rewardedIosDefine =
      String.fromEnvironment('ADMOB_REWARDED_IOS');

  static const String androidRewardedUnitId =
      'ca-app-pub-1953373847953177/3180968465';
  static const String iosRewardedUnitId =
      'ca-app-pub-1953373847953177/2630304127';

  static bool get _ios =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static String get rewarded {
    final define = _ios ? _rewardedIosDefine : _rewardedAndroidDefine;
    if (usable(define)) return define;
    return _ios ? iosRewardedUnitId : androidRewardedUnitId;
  }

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
