// Preparing the device before a flight: one button in the library, real
// progress, and a mark on each story that will play with the radio off.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/narration_source.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/audio/offline_pack.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/library/library_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stories as the shelf sees them: a clip length is what makes a story part of
/// the offline set at all, so a test story without one would be skipped. The
/// real bank merges those lengths in from audio_lengths.json.
List<Story> _stories(int count) {
  final raw =
      jsonDecode(File('assets/stories/stories.json').readAsStringSync())
          as Map<String, dynamic>;
  final bank = (raw['stories'] as List).cast<Map<String, dynamic>>();
  return [
    for (var i = 0; i < count; i++)
      () {
        final source = bank[i % bank.length];
        return Story(
          id: 's${(i + 1).toString().padLeft(2, '0')}',
          writingTargetMinutes: 5,
          titleAr: source['titleAr'] as String,
          titleEn: source['titleEn'] as String,
          pages: (source['pages'] as List).cast<String>(),
          promptsAr: (source['promptsAr'] as List).cast<String>(),
          promptsEn: (source['promptsEn'] as List).cast<String>(),
          cover: source['art']?['cover'] as String?,
          ageBand: source['ageBand'] as String? ?? '5-7',
          theme: source['theme'] as String? ?? 'family',
          audioSeconds: 200,
        );
      }(),
  ];
}

class _ProBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(configured: true, pro: true);
}

/// A device with some clips already on it and a network that answers for the
/// rest, or refuses for the ids in [broken].
class _FakeResolver implements NarrationResolver {
  _FakeResolver({Set<String>? ready, this.broken = const {}})
      : _ready = {...?ready};

  final Set<String> _ready;
  final Set<String> broken;
  final List<String> asked = <String>[];

  @override
  Future<bool> isReadyOffline(String storyId, int parts) async =>
      _ready.contains(storyId);

  @override
  Future<List<NarrationSource>> resolveParts(String storyId, int parts,
      {NarrationProgress? onProgress}) async {
    asked.add(storyId);
    if (broken.contains(storyId)) return const <NarrationSource>[];
    _ready.add(storyId);
    return [
      for (var i = 0; i < parts; i++)
        NarrationSource(NarrationSourceKind.cache, '/tmp/$storyId-$i.m4a'),
    ];
  }

  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError(
      'the pack must not touch ${invocation.memberName}');
}

void main() {
  group('the pack', () {
    late List<Story> stories;

    setUp(() => stories = _stories(4));

    test('a scan finds what is already on the device and asks for nothing',
        () async {
      final resolver = _FakeResolver(ready: {stories[1].id});
      final c = ProviderContainer(overrides: [
        narrationResolverProvider.overrideWithValue(resolver),
      ]);
      addTearDown(c.dispose);
      await c.read(offlinePackProvider.notifier).scan(stories);
      final state = c.read(offlinePackProvider);
      expect(state.ready, {stories[1].id});
      expect(state.scanning, isFalse);
      expect(state.missing, 3,
          reason: 'three stories are not on the device yet');
      expect(state.complete, isFalse);
      expect(resolver.asked, isEmpty,
          reason: 'a scan must never start a download');
    });

    test('the button fetches the rest and the bar moves story by story',
        () async {
      final resolver = _FakeResolver(ready: {stories.first.id});
      final c = ProviderContainer(overrides: [
        narrationResolverProvider.overrideWithValue(resolver),
      ]);
      addTearDown(c.dispose);
      final notifier = c.read(offlinePackProvider.notifier);
      await notifier.scan(stories);

      final seen = <int>[];
      final sub = c.listen(offlinePackProvider, (_, next) {
        if (next.downloading) seen.add(next.done);
      });
      addTearDown(sub.close);

      await notifier.downloadRest(stories);
      final state = c.read(offlinePackProvider);
      expect(state.downloading, isFalse);
      expect(state.ready, stories.map((s) => s.id).toSet());
      expect(state.complete, isTrue);
      expect(seen, isNotEmpty);
      expect(seen, orderedEquals([...seen]..sort()),
          reason: 'the count a parent watches must only go up');
      expect(resolver.asked, containsAll(stories.skip(1).map((s) => s.id)));
      expect(resolver.asked, isNot(contains(stories.first.id)),
          reason: 'a story already on the device is not fetched again');
    });

    test('a story that will not download is named, and the rest still land',
        () async {
      final resolver = _FakeResolver(broken: {stories[2].id});
      final c = ProviderContainer(overrides: [
        narrationResolverProvider.overrideWithValue(resolver),
      ]);
      addTearDown(c.dispose);
      final notifier = c.read(offlinePackProvider.notifier);
      await notifier.scan(stories);
      await notifier.downloadRest(stories);
      final state = c.read(offlinePackProvider);
      expect(state.failed, [stories[2].id]);
      expect(state.ready, isNot(contains(stories[2].id)));
      expect(state.ready.length, stories.length - 1);
    });
  });

  group('the library', () {
    testWidgets('offers the download above the shelf, then says it is ready',
        (t) async {
      final stories = _stories(12);
      final resolver = _FakeResolver(ready: stories.map((s) => s.id).toSet());
      SharedPreferences.setMockInitialValues({
        'bedtimestories_progress_v1':
            '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}',
      });
      final prefs = await SharedPreferences.getInstance();
      // One story is not on the device, so the button has work to do.
      resolver._ready.remove(stories[10].id);
      final container = ProviderContainer(overrides: [
        prefsProvider.overrideWithValue(prefs),
        storyBankProvider.overrideWith((ref) async => stories),
        narrationResolverProvider.overrideWithValue(resolver),
        // A subscriber: every story is unlocked, so the offline pack covers
        // the whole shelf. (Non-subscribers only fetch unlocked audio.)
        billingProvider.overrideWith(() => _ProBilling()),
      ]);
      addTearDown(container.dispose);
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const LibraryPage(),
        ),
      ));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 50));
        if (find.byKey(const Key('offline-download')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text('نزّل الباقي'), findsOneWidget);
      // A story already on the device carries the done mark, and the mark is
      // not the paywall lock: two different reasons a story will not open must
      // not look like the same thing.
      expect(find.byIcon(Icons.download_done), findsWidgets);
      final marked = find.ancestor(
        of: find.byIcon(Icons.download_done).first,
        matching: find.byType(Stack),
      );
      expect(
        find.descendant(of: marked, matching: find.byIcon(Icons.lock_outline)),
        findsNothing,
      );
      await t.tap(find.byKey(const Key('offline-download')));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('كل الحكايات جاهزة للقراءة بلا إنترنت'), findsOneWidget);
      expect(resolver.asked, [stories[10].id]);
    });
  });
}
