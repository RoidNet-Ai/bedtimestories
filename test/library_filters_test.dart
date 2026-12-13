// A shelf of thirty-seven is past the size where a parent can scan it. The
// bank already says who each story is for, so the shelf asks instead of making
// them guess: an age band and a theme, and what the chip promises is what the
// grid shows.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Story> _bank() {
  final raw =
      jsonDecode(File('assets/stories/stories.json').readAsStringSync())
          as Map<String, dynamic>;
  return (raw['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> _openLibrary(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({
    'bedtimestories_progress_v1':
        '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar","readIds":[],"paywallShown":false}',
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
  await t.tap(find.byIcon(Icons.auto_stories_outlined));
  // The bank is a FutureProvider over a bundled asset. Its load is real IO, so
  // pump until the grid is actually on screen instead of guessing how long it
  // takes; a shelf that never loads must fail loudly rather than pass.
  for (var i = 0; i < 40; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
    if (find.byType(SliverGrid).evaluate().isNotEmpty) return;
  }
  fail('the library shelf never rendered its grid');
}

void main() {
  test('every theme and age band in the bank has a label in both languages',
      () {
    final bank = _bank();
    final ar = Strings('ar');
    final en = Strings('en');
    for (final band in bank.map((s) => s.ageBand).toSet()) {
      final key = 'age${band.replaceAll('-', '')}';
      expect(ar.t(key), isNot(key), reason: 'no Arabic label for $band');
      expect(en.t(key), isNot(key), reason: 'no English label for $band');
    }
    for (final theme in bank.map((s) => s.theme).toSet()) {
      final key = 'theme_$theme';
      expect(ar.t(key), isNot(key), reason: 'no Arabic label for $theme');
      expect(en.t(key), isNot(key), reason: 'no English label for $theme');
    }
  });

  testWidgets('the age and theme chips narrow the grid to what they promise',
      (t) async {
    final bank = _bank();
    final youngest = bank.where((s) => s.ageBand == '3-5').length;
    final animals = bank.where((s) => s.theme == 'animals').length;

    await _openLibrary(t);
    expect(_gridCount(t), bank.length,
        reason: 'the unfiltered shelf should hold every story');

    await t.tap(find.text('٣ إلى ٥ سنوات'));
    await t.pump(const Duration(seconds: 1));
    expect(_gridCount(t), youngest,
        reason: 'the 3 to 5 chip promised $youngest stories');
    for (final story in bank.where((s) => s.ageBand == '3-5').take(3)) {
      expect(find.text(story.titleAr), findsWidgets,
          reason: '${story.id} is 3 to 5 but is not on the 3 to 5 shelf');
    }

    await t.tap(find.text('كل الأعمار'));
    await t.pump(const Duration(seconds: 1));
    expect(_gridCount(t), bank.length,
        reason: 'clearing the age did not put the shelf back');

    await t.tap(find.text('الحيوانات'));
    await t.pump(const Duration(seconds: 1));
    expect(_gridCount(t), animals,
        reason: 'the animals chip promised $animals stories');

    await t.tap(find.text('كل المواضيع'));
    await t.pump(const Duration(seconds: 1));
    expect(_gridCount(t), bank.length,
        reason: 'clearing the theme did not put the shelf back');
  });
}

/// What the grid says it would build. The grid is lazy, so counting rendered
/// cards would only count the visible rows and pass over a wrong filter.
int _gridCount(WidgetTester t) {
  final grid = t.widget<SliverGrid>(find.byType(SliverGrid));
  final delegate = grid.delegate as SliverChildBuilderDelegate;
  return delegate.childCount ?? 0;
}
