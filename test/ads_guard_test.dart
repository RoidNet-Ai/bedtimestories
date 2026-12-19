import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bedtimestories/core/ads/ads_ids.dart';

/// Code only: line and block comments blanked, string literals masked, and the
/// line count kept so an offence reports the line a person can open. ad_config
/// documents the rule with the words "AdRequest() is a personalised request",
/// and a scan over raw text reads that sentence as an offence.
List<String> codeLines(String source) {
  final out = <String>[];
  var inBlock = false;
  for (final raw in source.split('\n')) {
    final line = StringBuffer();
    var i = 0;
    while (i < raw.length) {
      if (inBlock) {
        final end = raw.indexOf('*/', i);
        if (end < 0) {
          i = raw.length;
        } else {
          inBlock = false;
          i = end + 2;
        }
        continue;
      }
      if (raw.startsWith('/*', i)) {
        inBlock = true;
        i += 2;
        continue;
      }
      if (raw.startsWith('//', i)) break;
      final ch = raw[i];
      if (ch == "'" || ch == '"') {
        line.write(ch);
        i++;
        while (i < raw.length) {
          final c = raw[i];
          line.write(c);
          i++;
          if (c == '\\') {
            if (i < raw.length) {
              line.write(raw[i]);
              i++;
            }
          } else if (c == ch) {
            break;
          }
        }
        continue;
      }
      line.write(ch);
      i++;
    }
    out.add(line.toString());
  }
  return out;
}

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

    test('all five formats have real distinct units on both platforms', () {
      expect(AdsIds.allUnitIds.length, 10);
      expect(AdsIds.allUnitIds.toSet().length, 10,
          reason: 'a unit id is reused across formats/platforms');
      for (final id in AdsIds.allUnitIds) {
        expect(AdsIds.usable(id), isTrue, reason: id);
      }
    });

    test('iOS ads are non-personalised, matching App Privacy', () {
      // No ATT prompt + PrivacyInfo NSPrivacyTracking=false + published
      // App Privacy "Tracking: None" means every iOS ad request must say
      // nonPersonalizedAds explicitly, through the one central request.
      final ids = File('lib/core/ads/ads_ids.dart').readAsStringSync();
      expect(ids, contains('AdRequest(nonPersonalizedAds: true)'),
          reason: 'the one request object must carry the flag itself');
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.endsWith('ads_ids.dart')) continue;
        final src = codeLines(entity.readAsStringSync()).join('\n');
        expect(src.contains('AdRequest('), isFalse,
            reason: '${entity.path} builds its own AdRequest; '
                'use AdsIds.request so iOS stays non-personalised');
      }
    });

    test('not a kids app: no child-directed ad treatment in code', () {
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final src = codeLines(entity.readAsStringSync()).join('\n');
        if (src.contains('AgeRestrictedTreatment.child') ||
            src.contains('tagForUnderAgeOfConsent: true') ||
            src.contains('isChildDirected = true') ||
            src.contains('MaxAdContentRating.g')) {
          offenders.add(entity.path);
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });
}
