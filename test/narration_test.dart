// Narration delivery: bundled clips play instantly, the rest are fetched once
// and cached, and the reader says so instead of showing a dead player.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/narration_player.dart';
import 'package:bedtimestories/core/audio/narration_source.dart';
import 'package:bedtimestories/core/config/narration_config.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the real player: the reader is what is under test here, and
/// no audio device exists in a widget test.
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

void main() {
  group('resolver', () {
    late Directory cache;

    setUp(() {
      cache = Directory.systemTemp.createTempSync('narration_test');
    });

    tearDown(() {
      if (cache.existsSync()) cache.deleteSync(recursive: true);
    });

    NarrationResolver resolver({
      Set<String>? bundled,
      http.Client? client,
      String base = 'https://example.test/narration/',
    }) =>
        NarrationResolver(
          bundled: bundled,
          client: client,
          remoteBaseUrl: base,
          // The download path is dormant in the app now that every story ships
          // inside it, so these tests turn it on deliberately to prove it still
          // works if it is ever needed again.
          allowDownload: true,
          cacheDirectory: () async => cache,
        );

    test('a bundled clip resolves to the asset, with no network', () async {
      var called = false;
      final r = resolver(
        bundled: {NarrationConfig.assetPath('s01')},
        client: MockClient((_) async {
          called = true;
          return http.Response('', 200);
        }),
      );
      final source = await r.resolve('s01');
      expect(source!.kind, NarrationSourceKind.asset);
      expect(source.path, 'assets/stories/audio/s01.m4a');
      expect(called, isFalse);
    });

    test('an unbundled clip downloads once, then comes from the cache',
        () async {
      var hits = 0;
      final r = resolver(
        bundled: {NarrationConfig.assetPath('s01')},
        client: MockClient((request) async {
          hits++;
          expect(request.url.path, endsWith('/s11.m4a'));
          return http.Response.bytes(List<int>.filled(2048, 7), 200);
        }),
      );
      final first = await r.resolve('s11');
      expect(first!.kind, NarrationSourceKind.cache);
      expect(File(first.path).lengthSync(), 2048);

      final second = await r.resolve('s11');
      expect(second!.kind, NarrationSourceKind.cache);
      expect(second.path, first.path);
      expect(hits, 1, reason: 'the second open must not hit the network');
    });

    test('a failed download leaves nothing behind and reports unavailable',
        () async {
      final r = resolver(
        bundled: const {},
        client: MockClient((_) async => http.Response('nope', 404)),
      );
      expect(await r.resolve('s12'), isNull);
      expect(cache.listSync(), isEmpty);
    });

    test('no network and no remote base means unavailable, not a crash',
        () async {
      final r = resolver(
        bundled: const {},
        base: '',
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      expect(await r.resolve('s13'), isNull);
    });

    test('a story read in two clips resolves both, in order', () async {
      final asked = <String>[];
      final r = resolver(
        bundled: const {},
        client: MockClient((request) async {
          asked.add(request.url.path);
          return http.Response.bytes(List<int>.filled(512, 3), 200);
        }),
      );
      final parts = await r.resolveParts('s40', 2);
      expect(parts, hasLength(2));
      expect(asked, [
        endsWith('/s40_1.m4a'),
        endsWith('/s40_2.m4a'),
      ], reason: 'the parts are fetched in play order, by part name');
      expect(parts[0].path, endsWith('s40_1.m4a'));
      expect(parts[1].path, endsWith('s40_2.m4a'));
    });

    test('one missing part means the story does not play at all', () async {
      final r = resolver(
        bundled: const {},
        client: MockClient((request) async => request.url.path.endsWith('_2.m4a')
            ? http.Response('gone', 404)
            : http.Response.bytes(List<int>.filled(512, 3), 200)),
      );
      expect(await r.resolveParts('s40', 2), isEmpty,
          reason: 'half a reading is worse than none: it stops mid-sentence');
    });

    test('progress is reported while downloading', () async {
      final seen = <double>[];
      final r = resolver(
        bundled: const {},
        client: MockClient(
            (_) async => http.Response.bytes(List<int>.filled(100, 1), 200)),
      );
      await r.resolve('s14', onProgress: seen.add);
      expect(seen, isNotEmpty);
      expect(seen.last, 1);
    });
  });

  group('reader bar', () {
    late List<Story> stories;
    late Story story;

    setUp(() async {
      final bank =
          jsonDecode(File('assets/stories/stories.json').readAsStringSync())
              as Map<String, dynamic>;
      stories = (bank['stories'] as List)
          .map((e) => Story.fromJson(e as Map<String, dynamic>))
          .toList();
      story = stories.first;
    });

    Future<void> pump(WidgetTester t, NarrationState state, {Story? withStory}) async {
      SharedPreferences.setMockInitialValues({
        'bedtimestories_progress_v1':
            '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}',
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [
        prefsProvider.overrideWithValue(prefs),
        storyBankProvider.overrideWith((ref) async => stories),
        narrationProvider.overrideWith(() => _FakeNarration(state)),
      ]);
      addTearDown(container.dispose);
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ReaderPage(args: ReaderArgs(story: withStory ?? story)),
        ),
      ));
      await t.pump(const Duration(milliseconds: 200));
    }

    testWidgets('a downloading clip shows a disabled control, not a player',
        (t) async {
      await pump(
          t,
          const NarrationState(
              phase: NarrationPhase.loading, downloadProgress: 0.4));
      expect(find.text('جارٍ تحميل الصوت'), findsOneWidget);
      final disabled =
          find.byWidgetPredicate((w) => w is IconButton && w.onPressed == null);
      expect(disabled, findsOneWidget);
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('a ready clip shows play and a scrubber', (t) async {
      await pump(
        t,
        const NarrationState(
          phase: NarrationPhase.ready,
          duration: Duration(minutes: 4, seconds: 24),
          position: Duration(minutes: 1, seconds: 12),
        ),
      );
      expect(find.text('جارٍ تحميل الصوت'), findsNothing);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('١:١٢ / ٤:٢٤'), findsOneWidget,
          reason: 'a started clip shows elapsed / total, never one bare number');
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });

    testWidgets('a swipe turns the page forward and back', (t) async {
      await pump(
        t,
        const NarrationState(
            phase: NarrationPhase.ready, duration: Duration(minutes: 4)),
      );
      expect(find.text('١ من ${Strings('ar').d('${story.pages.length}')}'), findsOneWidget);
      await t.fling(find.byType(Scaffold), const Offset(-320, 0), 1200);
      await t.pumpAndSettle();
      expect(find.text('٢ من ${Strings('ar').d('${story.pages.length}')}'), findsOneWidget);
      await t.fling(find.byType(Scaffold), const Offset(320, 0), 1200);
      await t.pumpAndSettle();
      expect(find.text('١ من ${Strings('ar').d('${story.pages.length}')}'), findsOneWidget);
    });

    // A competitor's three-star review complains that some stories "do not
    // open" and answer with a red panel in English. The failure to avoid is the
    // silent one: the bar used to vanish here, so a parent's tap did nothing
    // and nothing on screen said why. A story that has a clip and cannot play
    // it now says so, in Arabic, with a way to try again.
    testWidgets('a clip that will not play says so, in Arabic, and offers retry',
        (t) async {
      // A story that has a clip: the bank fills audioSeconds in from the
      // manifest, and this test builds the stories straight from stories.json,
      // so the clip is stated here.
      await pump(t, const NarrationState(phase: NarrationPhase.unavailable),
          withStory: story.withAudio(264));
      expect(find.byType(Slider), findsNothing);
      expect(find.text('تعذّر تشغيل التسجيل'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
      expect(find.text('Could not play the recording'), findsNothing,
          reason: 'an English failure message in an Arabic reader is the '
              'complaint this state exists to avoid');
    });

    testWidgets('a story with no clip at all says that, quietly', (t) async {
      await pump(t, const NarrationState(phase: NarrationPhase.unavailable),
          withStory: story.withAudio(null));
      expect(find.byType(Slider), findsNothing);
      expect(find.text('لا يوجد تسجيل لهذه الحكاية بعد'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsNothing,
          reason: 'there is nothing to retry when there is no clip');
    });
  });
}
