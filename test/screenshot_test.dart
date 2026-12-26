// Renders either supported locale with the bundled font and real art:
//   STORE_SHOTS=1 STORE_LOCALE=en flutter test test/screenshot_test.dart --update-goldens
//   STORE_SHOTS=1 STORE_LOCALE=ar flutter test test/screenshot_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/narration_player.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/core/theme/app_theme.dart';
import 'package:bedtimestories/features/home/home_page.dart';
import 'package:bedtimestories/features/library/library_page.dart';
import 'package:bedtimestories/features/onboarding/onboarding_page.dart';
import 'package:bedtimestories/features/paywall/paywall_page.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:bedtimestories/features/settings/settings_page.dart';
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
const _shotLocales = {'ar', 'en'};

String get _shotLocaleCode {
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

Locale get _shotLocale => Locale(_shotLocaleCode);

String get _shotDirectory => 'screenshots/$_shotLocaleCode';

/// The screenshots render the player's states directly; no audio device exists
/// in a test, so the real controller is stubbed.
/// Billing as a shipped build reports it: the store is configured and nothing
/// is bought yet, so the locked stories show their lock.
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

/// Widget tests decode images on a real event loop, so give the assets time
/// inside runAsync before taking a golden.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  testWidgets('localized screens with art', skip: !_runShots, (t) async {
    final locale = _shotLocale;
    final screenshotDirectory = _shotDirectory;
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
    // The bank provider merges the measured clip lengths in; these frames are
    // built by hand, so they do the same merge. Without it every card reads
    // "0 دقائق" and the offline line has nothing true to say.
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
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(
          () => _FakeBilling(const BillingState(configured: true))),
      narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
            phase: NarrationPhase.ready,
            playing: true,
            duration: Duration(minutes: 4, seconds: 24),
            position: Duration(minutes: 1, seconds: 12),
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
            locale: locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: AppTheme.build(Brightness.dark),
            home: child,
          ),
        );

    Directory('test/$screenshotDirectory').createSync(recursive: true);

    // First launch: hero art, one promise, one button.
    await t.pumpWidget(wrap(const OnboardingPage()));
    await _settle(t);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('$screenshotDirectory/onboarding.png'));

    await t.pumpWidget(wrap(const HomePage()));
    await _settle(t);
    final element = t.element(find.textContaining(
      _shotLocaleCode == 'ar' ? 'حكاية' : 'Tonight',
    ).first);
    final style = DefaultTextStyle.of(element).style;
    expect(
      [style.fontFamily, ...?style.fontFamilyFallback],
      contains('Almarai'),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/home.png'),
    );

    await t.pumpWidget(wrap(const LibraryPage()));
    await _settle(t);
    // The offline line asks the device what it already has, once, off the
    // build. Wait for that answer instead of photographing the frame before
    // the shelf knows whether it is ready.
    for (var i = 0; i < 40; i++) {
      if (find.textContaining(
              _shotLocaleCode == 'ar' ? 'بلا إنترنت' : 'without internet')
          .evaluate()
          .isNotEmpty) {
        break;
      }
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining(
      _shotLocaleCode == 'ar' ? 'بلا إنترنت' : 'without internet',
    ), findsWidgets,
        reason: 'the shelf has to say what works with no connection');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/library.png'),
    );

    // A story the shelf does not lock. Opening a premium story directly would
    // produce a frame set that contradicts itself: locked on the shelf, being
    // read in the reader. STORE_READER_STORY_ID selects a free story for a
    // requested capture; when absent, retain the first-free default.
    final requestedStoryId = Platform.environment['STORE_READER_STORY_ID'];
    final story = requestedStoryId == null || requestedStoryId.isEmpty
        ? stories.firstWhere((s) => s.free)
        : stories.firstWhere(
            (s) => s.id == requestedStoryId,
            orElse: () => throw StateError(
              'Unknown STORE_READER_STORY_ID: $requestedStoryId',
            ),
          );
    expect(
      story.free,
      isTrue,
      reason: 'the reader capture must use a story the shelf does not lock',
    );
    await t.pumpWidget(wrap(ReaderPage(args: ReaderArgs(story: story))));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/reader.png'),
    );

    // A story whose narration is still being fetched the first time it opens:
    // a disabled control that says so, never a broken player.
    final loadingContainer = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
            phase: NarrationPhase.loading,
            downloadProgress: 0.42,
          ))),
    ]);
    addTearDown(loadingContainer.dispose);
    await t.pumpWidget(UncontrolledProviderScope(
      container: loadingContainer,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.build(Brightness.dark),
        home: ReaderPage(args: ReaderArgs(story: story)),
      ),
    ));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/reader_loading.png'),
    );

    // The place a parent stopped at last night: the player is parked there, so
    // the clock reads the place and the length together (1:24 / 4:24) and the
    // chip offers the way back to the beginning. This is the frame that answers
    // نوري's complaint: a parent should never have to find their way back into a
    // story they were halfway through.
    final resumePrefs = StoriesProgress(
      onboarded: true,
      disclaimerAccepted: true,
      themeCode: 'dark',
      positions: {story.id: 84},
    );
    await prefs.setString(
        'bedtimestories_progress_v1', jsonEncode(resumePrefs.toJson()));
    final resumeContainer = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
            phase: NarrationPhase.ready,
            duration: Duration(minutes: 4, seconds: 24),
            position: Duration(seconds: 84),
          ))),
    ]);
    addTearDown(resumeContainer.dispose);
    await t.pumpWidget(UncontrolledProviderScope(
      container: resumeContainer,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.build(Brightness.dark),
        home: ReaderPage(args: ReaderArgs(story: story)),
      ),
    ));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/reader_resume.png'),
    );
    await prefs.setString(
        'bedtimestories_progress_v1', jsonEncode(state.toJson()));

    await t.pumpWidget(wrap(const SettingsPage()));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/settings.png'),
    );

    // The overflow path: a page too long for any type step. It scrolls inside
    // a box trimmed to whole lines, so no line is sliced at the player.
    final longPage =
        List.filled(3, story.pagesIn(_shotLocaleCode).first).join(' ');
    final longStory = Story(
      id: 'long',
      writingTargetMinutes: 10,
      titleAr: story.titleAr,
      titleEn: story.titleEn,
      pages: [longPage],
      pagesEn: _shotLocaleCode == 'en' ? [longPage] : const [],
      promptsAr: story.promptsAr,
      promptsEn: story.promptsEn,
      cover: story.cover,
      scenes: story.scenes,
    );
    await t.pumpWidget(wrap(ReaderPage(args: ReaderArgs(story: longStory))));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/reader_long.png'),
    );

    // The purchase sheet as it appears when the store is configured but no
    // product has come back yet: a real message and a way out, never a dead
    // button. This is also the only way to see it in a build with no store
    // keys, where paid stories stay locked (fail-closed).
    final gateContainer = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      billingProvider.overrideWith(_StubBilling.new),
    ]);
    addTearDown(gateContainer.dispose);
    await t.pumpWidget(UncontrolledProviderScope(
      container: gateContainer,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.build(Brightness.light),
        home: const PaywallPage(),
      ),
    ));
    await _settle(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$screenshotDirectory/paywall.png'),
    );
  });
}


/// Billing that is switched on with no offering yet, so the sheet renders its
/// "not available right now" state.
class _StubBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(configured: true);
}
