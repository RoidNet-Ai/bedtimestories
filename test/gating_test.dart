// The free/paid split, fail-closed: free stories open for everyone, locked
// ones show a lock and open the locked screen (never the pages, never the
// audio), the purchase screen sits behind the parental gate, and a purchase
// unlocks everything. No store keys changes nothing: paid stays locked.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/paywall/paywall_page.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Billing as the store would report it, without touching RevenueCat.
class _FakeBilling extends BillingNotifier {
  _FakeBilling(this._state);
  final BillingState _state;
  @override
  BillingState build() => _state;
}

/// The gate in front of the purchase: read the sum it shows, answer it.
Future<void> _passGate(WidgetTester t) async {
  final prompt = t
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data ?? '')
      .firstWhere((d) => RegExp(r'[\u0660-\u0669]+ [×+] ').hasMatch(d));
  final match = RegExp(r'([\u0660-\u0669]+) ([×+]) ([\u0660-\u0669]+)')
      .firstMatch(prompt)!;
  int value(String arabic) => int.parse(
    arabic.split('').map((c) => (c.codeUnitAt(0) - 0x660).toString()).join(),
  );
  final a = value(match.group(1)!);
  final b = value(match.group(3)!);
  final sum = match.group(2) == '×' ? a * b : a + b;
  final arabic = sum
      .toString()
      .split('')
      .map((d) => String.fromCharCode(0x660 + int.parse(d)))
      .join();
  await t.enterText(find.byType(TextField), arabic);
  await t.tap(find.text(Strings('ar').t('gateContinue')));
  await t.pump(const Duration(milliseconds: 800));
  await t.pump(const Duration(milliseconds: 800));
}

void main() {
  final bank = jsonDecode(
    File('assets/stories/stories.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final stories = (bank['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();

  Future<void> pumpApp(WidgetTester t, {required bool pro}) async {
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1': '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"en","themeCode":"dark"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        storyBankProvider.overrideWith((ref) async => stories),
        billingProvider.overrideWith(
          () => _FakeBilling(BillingState(configured: true, pro: pro)),
        ),
      ],
    );
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BedtimeStoriesApp(),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> openLibrary(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.auto_stories_outlined).last);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('without a purchase, a locked story opens the locked screen, '
      'and the paywall sits behind the parental gate', (t) async {
    await pumpApp(t, pro: false);
    await openLibrary(t);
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
    // The locked screen: no pages, no paywall yet, a parent choice instead.
    expect(find.text(Strings('ar').t('lockedBody')), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);

    await t.tap(find.text(Strings('ar').t('paywallTitle')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PaywallPage), findsNothing,
        reason: 'the purchase screen sits behind the parental gate');
    await _passGate(t);
    expect(find.byType(PaywallPage), findsOneWidget);
  });

  testWidgets('a free story opens straight into the reader', (t) async {
    await pumpApp(t, pro: false);
    await openLibrary(t);
    // The shelf shows the Arabic title now that the app is Arabic only.
    final bank = jsonDecode(
      File('assets/stories/stories.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final story = (bank['stories'] as List).firstWhere(
      (e) =>
          (e as Map<String, dynamic>)['titleEn'] ==
          'The Elephant Who Loved Rain',
    ) as Map<String, dynamic>;
    final freeTitle = find.text(story['titleAr'] as String);
    expect(freeTitle, findsOneWidget);
    await t.tap(freeTitle);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);
  });

  testWidgets('with the purchase, nothing is locked', (t) async {
    await pumpApp(t, pro: true);
    await openLibrary(t);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('with no store keys, paid stories stay locked (fail-closed)',
      (t) async {
    await pumpApp(t, pro: false);
    // pumpApp configures billing; re-pump with an unconfigured store instead.
    await t.pumpWidget(const SizedBox.shrink());
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1':
          '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"en"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        storyBankProvider.overrideWith((ref) async => stories),
        billingProvider.overrideWith(() => _FakeBilling(const BillingState())),
      ],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const BedtimeStoriesApp(),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await openLibrary(t);
    for (var i = 0;
        i < 12 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.lock_outline), findsWidgets,
        reason: 'a missing RevenueCat key must never open the paid bank');
  });
}
