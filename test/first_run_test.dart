import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first run renders and lands on onboarding', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container =
        ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const BedtimeStoriesApp(),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    // Arabic only since 2026-12-13, so the button reads Arabic. The text comes
    // from the table rather than being typed here, so a copy change moves both.
    expect(find.text(Strings('ar').t('onboardingDone')), findsOneWidget);
  });
}
