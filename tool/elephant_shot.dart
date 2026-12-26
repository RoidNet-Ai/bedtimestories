// Renders the elephant story's reader at the store capture size, so frame 10 of
// the Arabic store set draws from a render of the current build instead of from
// a CI artifact:
//
//   STORE_SHOTS=1 flutter test tool/elephant_shot.dart --update-goldens
//
// Art-lane tooling. It mirrors test/screenshot_test.dart (same fonts, same
// providers, same canvas) because that harness renders its reader shot from the
// first free story and has no way to name another one. It does not modify that
// file: test/ belongs to the app lane.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/narration_player.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/core/theme/app_theme.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The story the frame is drawn from. s02 is the elephant, the one frame 10 of
/// the shipped set shows; the harness's own reader shot is s01, the moon.
const String kStoryId = 's02';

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

class _FakeBilling extends BillingNotifier {
  _FakeBilling(this._state);
  final BillingState _state;
  @override
  BillingState build() => _state;
}

class _FakeNarration extends NarrationController {
  _FakeNarration(this._initial);
  final NarrationState _initial;
  @override
  NarrationState build() => _initial;
  @override
  Future<void> load(String storyId,
      {List<int> partSeconds = const <int>[]}) async {}
  @override
  Future<void> toggle() async {}
  @override
  Future<void> stop() async {}
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  testWidgets('arabic elephant reader', skip: !_runShots, (t) async {
    await _loadFonts();
    await _loadIcons();
    const state = StoriesProgress(
      onboarded: true,
      disclaimerAccepted: true,
      themeCode: 'dark',
    );
    SharedPreferences.setMockInitialValues(
        {'bedtimestories_progress_v1': jsonEncode(state.toJson())});
    final prefs = await SharedPreferences.getInstance();
    final bankJson =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    final lengths = jsonDecode(
        File('assets/stories/audio_lengths.json').readAsStringSync()) as Map;
    final seconds = (lengths['seconds'] as Map).cast<String, num>();
    final partLengths =
        ((lengths['parts'] as Map?) ?? const {}).cast<String, List>();
    final stories = (bankJson['stories'] as List).map((e) {
      final json = e as Map<String, dynamic>;
      final id = json['id'] as String;
      return Story(
        id: id,
        writingTargetMinutes: json['writingTargetMinutes'] as int,
        titleAr: json['titleAr'] as String,
        titleEn: json['titleEn'] as String,
        pages: (json['pages'] as List).cast<String>(),
        pagesEn: (json['pagesEn'] as List?)?.cast<String>() ?? const [],
        promptsAr: (json['promptsAr'] as List).cast<String>(),
        promptsEn: (json['promptsEn'] as List).cast<String>(),
        cover: json['art']?['cover'] as String?,
        scenes: ((json['art']?['scenes'] as List?) ?? const []).cast<String>(),
        ageBand: json['ageBand'] as String,
        theme: json['theme'] as String,
        moralAr: json['moralAr'] as String,
        moralEn: json['moralEn'] as String,
        free: json['free'] as bool? ?? false,
        audioSeconds: seconds[id]?.toInt(),
        audioParts: partLengths[id]?.length ?? 1,
        audioPartSeconds:
            (partLengths[id] ?? const <dynamic>[])
                .map((n) => (n as num).toInt())
                .toList(),
      );
    }).toList();
    final story = stories.firstWhere((s) => s.id == kStoryId);
    // The clock is the story's own measured clip, not a fixture: a store frame
    // that shows a length the app does not have is a small lie of the same kind
    // as an Arabic-Indic digit.
    final total = Duration(seconds: story.audioSeconds ?? 0);
    const position = Duration(minutes: 1, seconds: 12);
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(
          () => _FakeBilling(const BillingState(configured: true))),
      narrationProvider.overrideWith(() => _FakeNarration(NarrationState(
            phase: NarrationPhase.ready,
            playing: true,
            duration: total,
            position: position < total ? position : Duration.zero,
          ))),
    ]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    Widget wrap(Widget child) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: AppTheme.build(Brightness.dark),
            home: child,
          ),
        );

    await t.pumpWidget(wrap(ReaderPage(args: ReaderArgs(story: story))));
    await _settle(t);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../test/screenshots/ar/reader_elephant.png'));
  });
}
