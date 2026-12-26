// A pushed page and a dialog both take their direction from above the Navigator, not from the
// screen that opens them. Set at the app root, every route and every dialog inherits it. Set on a
// screen, everything that screen opens falls back to the MaterialApp default, which is left to
// right: an Arabic page and six Arabic dialogs shipped laid out LTR that way in a sibling app whose
// home screen was correctly RTL.
//
// This guard holds the direction where it belongs, at the root, so a later refactor cannot move it
// back down to a screen. It asserts nothing about individual pages on purpose: when the root sets
// the direction, a per-page direction test cannot fail, and a test that cannot fail is not a guard.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/state/app_state.dart';

/// The direction a route opened from here would inherit: the Navigator's own context.
Future<TextDirection> _rootDirection(WidgetTester tester, String localeCode) async {
  SharedPreferences.setMockInitialValues({
    'bedtimestories_progress_v1': jsonEncode({
      'onboarded': true,
      'disclaimerAccepted': true,
      'localeCode': localeCode,
    }),
  });
  final prefs = await SharedPreferences.getInstance();
  final container =
      ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const BedtimeStoriesApp(),
  ));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  return Directionality.of(tester.element(find.byType(Navigator).first));
}

void main() {
  testWidgets('the app root sets the direction above the navigator', (tester) async {
    expect(
      await _rootDirection(tester, 'ar'),
      TextDirection.rtl,
      reason: 'Arabic must reach the Navigator, not only the home screen',
    );
  });

  testWidgets('asking for English lands on English, laid out left to right',
      (tester) async {
    // The app declares Arabic and English since 2026-12-22, and the root is
    // where that has to reach the Navigator: a request for English must give
    // an English root, not an Arabic screen with English text inside it.
    expect(
      await _rootDirection(tester, 'en'),
      TextDirection.ltr,
      reason: 'English is declared, so its direction must reach the Navigator',
    );
  });
}
