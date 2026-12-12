// Renders the Arabic screens with the bundled Almarai font and writes PNGs:
//   flutter test test/screenshot_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

final bool _runShots = Platform.environment['STORE_SHOTS'] == '1';

void main() {
  testWidgets('arabic home and reader render in Almarai', skip: !_runShots, (t) async {
    await _loadFonts();
    await _loadIcons();
    const state = StoriesProgress(
      onboarded: true,
      disclaimerAccepted: true,
      localeCode: 'ar',
    );
    SharedPreferences.setMockInitialValues(
        {'bedtimestories_progress_v1': jsonEncode(state.toJson())});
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

    final element = t.element(find.textContaining('حكاية').first);
    final style = DefaultTextStyle.of(element).style;
    expect([style.fontFamily, ...?style.fontFamilyFallback], contains('Almarai'));

    Directory('test/screenshots/ar').createSync(recursive: true);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screenshots/ar/home.png'));

    // The reading page: large Arabic text on the paper background.
    final bank = jsonDecode(File('assets/stories/stories.json').readAsStringSync())
        as Map<String, dynamic>;
    final all = (bank['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(all, isNotEmpty);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Almarai',
          scaffoldBackgroundColor: const Color(0xFFFBF7EE),
        ),
        home: ReaderPage(args: ReaderArgs(story: all.first)),
      ),
    ));
    await t.pump(const Duration(seconds: 1));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('screenshots/ar/reader.png'));
  });
}
