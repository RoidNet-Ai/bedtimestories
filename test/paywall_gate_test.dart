// The purchase screen sits behind the parental gate:
// a locked story asks the adult question first, and the paywall opens only
// after a correct answer. The capture at the bottom renders the gate with the
// app's own font and art:
//   STORE_SHOTS=1 STORE_LOCALE=en flutter test test/paywall_gate_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/paywall/paywall_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBilling extends BillingNotifier {
  _FakeBilling(this._state);
  final BillingState _state;
  @override
  BillingState build() => _state;
}

final bool _runShots = Platform.environment['STORE_SHOTS'] == '1';
const _shotLocales = {'ar', 'en'};

String get _captureLocaleCode {
  final locale = Platform.environment['STORE_LOCALE'];
  if (locale == null || locale.isEmpty) {
    throw StateError('STORE_LOCALE is required for screenshot captures.');
  }
  if (!_shotLocales.contains(locale)) {
    throw StateError(
      'Unsupported STORE_LOCALE: $locale. Use ar or en.',
    );
  }
  return locale;
}

Future<void> _loadIcons() async {
  final loader = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await loader.load();
}

Future<void> _loadFonts() async {
  for (final f in [
    'Almarai-Regular.ttf',
    'Almarai-Bold.ttf',
    'Almarai-ExtraBold.ttf',
  ]) {
    final loader = FontLoader('Almarai')
      ..addFont(rootBundle.load('assets/fonts/almarai/$f'));
    await loader.load();
  }
}


/// Widget tests decode images on a real event loop, so give the art time
/// inside runAsync before taking the golden.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

/// The two numbers the gate is asking about and the operator between them,
/// read back from the question the dialog actually shows, in Latin digits.
({int a, int b, String op})? _question(WidgetTester t) {
  for (final widget in t.widgetList<Text>(find.byType(Text))) {
    final text = widget.data ?? '';
    final match = RegExp(r'([0-9]+) ([×+]) ([0-9]+)')
        .firstMatch(text);
    if (match != null) {
      int value(String digits) => int.parse(digits);
      return (
        a: value(match.group(1)!),
        b: value(match.group(3)!),
        op: match.group(2)!,
      );
    }
  }
  return null;
}


void main() {
  final bank =
      jsonDecode(File('assets/stories/stories.json').readAsStringSync())
          as Map<String, dynamic>;
  final stories = (bank['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();

  /// The whole app, with billing configured and nothing bought, on the shelf.
  Future<void> pumpShelf(
    WidgetTester t, {
    bool pro = false,
    String localeCode = 'ar',
  }) async {
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1': jsonEncode({
        'onboarded': true,
        'disclaimerAccepted': true,
        'localeCode': localeCode,
        'themeCode': 'dark',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(
          () => _FakeBilling(BillingState(configured: true, pro: pro))),
    ]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
        container: container, child: const BedtimeStoriesApp()));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    // The shelf tab, then a beat for the grid.
    await t.tap(find.byIcon(Icons.auto_stories_outlined).last);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('a locked story asks the adult question before the paywall',
      (t) async {
    await pumpShelf(t);
    for (var i = 0;
        i < 12 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.lock_outline), findsWidgets);

    await t.tap(find.byIcon(Icons.lock_outline).first);
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    // The locked screen first; the parent picks the paywall there.
    expect(find.text(Strings('ar').t('lockedBody')), findsOneWidget);
    await t.tap(find.text(Strings('ar').t('paywallTitle')));
    await t.pump(const Duration(milliseconds: 400));

    // The gate, and not the purchase screen.
    expect(find.text(Strings('ar').t('gateTitle')), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);

    // A wrong answer keeps the gate up and still shows no paywall.
    await t.enterText(find.byType(TextField), '1');
    await t.tap(find.text(Strings('ar').t('gateContinue')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PaywallPage), findsNothing);
    expect(find.text(Strings('ar').t('gateWrong')), findsOneWidget);

    // The right answer, in Latin digits as the app asks it.
    final question = _question(t);
    expect(question, isNotNull, reason: 'the gate shows a question to answer');
    expect(question!.op, '×',
        reason: 'the purchase gate asks a multiplication, not a small sum');
    final product = question.a * question.b;
    await t.enterText(find.byType(TextField), '$product');
    await t.tap(find.text(Strings('ar').t('gateContinue')));
    await t.pump(const Duration(milliseconds: 800));
    await t.pump(const Duration(milliseconds: 800));

    expect(find.byType(PaywallPage), findsOneWidget);
  });

  testWidgets('the purchase question is two digits times one, drawn fresh',
      (t) async {
    final seen = <String>{};
    await pumpShelf(t);
    for (var i = 0;
        i < 12 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byIcon(Icons.lock_outline).first);
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 3; i++) {
      await t.tap(find.text(Strings('ar').t('paywallTitle')));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      final q = _question(t);
      expect(q, isNotNull);
      expect(q!.a, inInclusiveRange(10, 99),
          reason: 'the first number is two digits, so 10 x 3 is the floor');
      expect(q.b, inInclusiveRange(3, 9),
          reason: 'the second is a single digit, so 99 x 9 is the ceiling');
      expect(q.op, '×');
      seen.add('${q.a}x${q.b}');
      // Close the dialog before the next opening.
      await t.tap(find.text(Strings('ar').t('cancel')));
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(seen.length, greaterThan(1),
        reason: 'a fixed pair would be learnable and is not a gate');
  });

  testWidgets('cancelling the gate opens nothing', (t) async {
    await pumpShelf(t);
    for (var i = 0;
        i < 12 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byIcon(Icons.lock_outline).first);
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text(Strings('ar').t('paywallTitle')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text(Strings('ar').t('cancel')));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(PaywallPage), findsNothing);
  });

  testWidgets('the gate, as it looks over the shelf',
      skip: !_runShots, (t) async {
    final localeCode = _captureLocaleCode;
    await _loadFonts();
    await _loadIcons();
    await pumpShelf(t, localeCode: localeCode);
    await _settle(t);
    // The lazy grid does not build offscreen cards, so the first paid lock
    // may be below the initial viewport. Scroll until it is built, just as the
    // other gate test does.
    for (var i = 0;
        i < 12 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    await t.tap(find.byIcon(Icons.lock_outline).first);
    await t.pump(const Duration(milliseconds: 600));
    await _settle(t);
    await t.tap(find.text(Strings(localeCode).t('paywallTitle')));
    await t.pump(const Duration(milliseconds: 400));
    await _settle(t);
    expect(find.text(Strings(localeCode).t('gateTitle')), findsOneWidget);
    Directory('test/screenshots/$localeCode').createSync(recursive: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$localeCode/parental_gate.png'),
    );
  });
}
