import 'package:flutter_test/flutter_test.dart';
import 'package:bedtimestories/core/ads/ads_ids.dart';

void main() {
  group('an ad unit id is used only when it is real', () {
    test('empty or blank ids keep ads off', () {
      expect(AdsIds.usable(''), isFalse);
      expect(AdsIds.usable('   '), isFalse);
    });

    test("Google's sample publisher keeps ads off", () {
      expect(AdsIds.usable('ca-app-pub-3940256099942544/6300978111'), isFalse);
    });

    test('placeholders keep ads off', () {
      expect(AdsIds.usable('PLACEHOLDER'), isFalse);
      expect(AdsIds.usable('ca-app-pub-1953373847953177/XXXX'), isFalse);
      expect(AdsIds.usable('YOUR_BANNER_UNIT_ID'), isFalse);
      expect(AdsIds.usable('TODO'), isFalse);
    });

    test('an app id without a unit keeps ads off', () {
      expect(AdsIds.usable('ca-app-pub-1953373847953177'), isFalse);
    });

    test('a real unit id is usable', () {
      expect(AdsIds.usable('ca-app-pub-1953373847953177/6347681145'), isTrue);
    });

    test('the committed rewarded units are real, never the sample', () {
      expect(AdsIds.usable(AdsIds.androidRewardedUnitId), isTrue);
      expect(AdsIds.usable(AdsIds.iosRewardedUnitId), isTrue);
      expect(AdsIds.rewarded, isNot(startsWith(AdsIds.samplePublisher)));
    });
  });
}
