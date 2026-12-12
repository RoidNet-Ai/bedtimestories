// The free path must survive a build with no store products: without
// RevenueCat keys nothing is gated, no lock appears, and the paywall is never
// pushed on open.
import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('no keys: nothing locked, no paywall on open', (t) async {
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1':
          '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"en","readIds":["s01","s02","s03"],"paywallShown":false}',
    });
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
    expect(find.text('Every story'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });
}
