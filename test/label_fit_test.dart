// A label in a fixed-width slot is a wrap waiting for a longer language: the
// settings segments and the bottom navigation divide one row into equal parts,
// so a label longer than its part breaks onto a second line while the row keeps
// the height of the longest one. That shipped once already ("Englis/h",
// "Norm/al") and the fix was a tick removed, not a rule the next table would
// know about. This holds every one of those labels to a single line, in every
// language the string tables declare.
import 'dart:convert';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/core/theme/app_theme.dart';
import 'package:bedtimestories/features/settings/settings_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(configured: true);
}

Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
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

/// How many lines this text needs in the width it was actually given. A label
/// that fits is laid out in one; a label that wraps reports two or more, which
/// is exactly the defect, measured rather than eyeballed.
int _lines(WidgetTester t, Finder finder) {
  final element = t.element(finder);
  final box = t.renderObject<RenderBox>(finder);
  final text = t.widget<Text>(finder);
  final style = text.style ?? DefaultTextStyle.of(element).style;
  final painter = TextPainter(
    text: TextSpan(text: text.data ?? '', style: style),
    textDirection: Directionality.of(element),
    textScaler: MediaQuery.textScalerOf(element),
    maxLines: null,
  )..layout(maxWidth: box.size.width);
  return painter.computeLineMetrics().length;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

Finder get _segmentLabels => find.descendant(
      of: find.byWidgetPredicate((w) =>
          w is SegmentedButton<String> || w is SegmentedButton<double>),
      matching: find.byType(Text),
    );

void main() {
  final locales = Strings.debugLocales.toList();

  // 360dp is the narrowest phone the app is expected on, so a label that fits
  // here fits the 390dp the screenshots are taken at.
  const size = Size(360, 800);

  testWidgets('no settings segment wraps, in any declared language',
      (t) async {
    expect(locales, contains('ar'), reason: 'the app is Arabic first');
    expect(locales.length, greaterThanOrEqualTo(2),
        reason: 'a guard over one language proves nothing about a second');
    await _loadFonts();
    for (final code in locales) {
      final state = StoriesProgress(
        onboarded: true,
        disclaimerAccepted: true,
        localeCode: code,
      );
      SharedPreferences.setMockInitialValues(
          {'bedtimestories_progress_v1': jsonEncode(state.toJson())});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [
        prefsProvider.overrideWithValue(prefs),
        billingProvider.overrideWith(_FakeBilling.new),
      ]);
      addTearDown(container.dispose);
      t.view.physicalSize = size * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(code),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.build(Brightness.dark),
          home: const SettingsPage(),
        ),
      ));
      await _settle(t);

      final labels = _segmentLabels.evaluate().length;
      expect(labels, greaterThanOrEqualTo(6),
          reason: '$code: the card has three segments in each of two rows');
      for (var i = 0; i < labels; i++) {
        final finder = _segmentLabels.at(i);
        final text = t.widget<Text>(finder).data ?? '';
        expect(_lines(t, finder), 1,
            reason: '$code: the segment "$text" wraps onto a second line');
      }
    }
  });

  testWidgets('no bottom navigation label wraps, in any declared language',
      (t) async {
    await _loadFonts();
    for (final code in locales) {
      final state = StoriesProgress(
        onboarded: true,
        disclaimerAccepted: true,
        localeCode: code,
      );
      SharedPreferences.setMockInitialValues({
        'bedtimestories_progress_v1': jsonEncode(state.toJson()),
      });
      final prefs = await SharedPreferences.getInstance();
      final container =
          ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
      addTearDown(container.dispose);
      t.view.physicalSize = size * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const BedtimeStoriesApp(),
      ));
      await t.pump(const Duration(seconds: 1));
      await _settle(t);

      final navLabels = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byType(Text),
      );
      expect(navLabels.evaluate(), isNotEmpty,
          reason: '$code: the shell draws its tabs');
      for (var i = 0; i < navLabels.evaluate().length; i++) {
        final finder = navLabels.at(i);
        final text = t.widget<Text>(finder).data ?? '';
        expect(_lines(t, finder), 1,
            reason: '$code: the tab "$text" wraps onto a second line');
      }
    }
  });
}
