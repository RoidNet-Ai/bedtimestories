import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads.dart';
import 'core/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [prefsProvider.overrideWithValue(prefs)],
  );
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const BedtimeStoriesApp(),
    ),
  );
  // Consent + ads SDK start with the app; banner/native/full-screen formats
  // load from here. Started in main (not in a widget) so widget tests never
  // touch the ads platform channel.
  container.read(adsProvider.notifier).ensureStarted();
}
