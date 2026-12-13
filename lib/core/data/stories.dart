import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/story.dart';

final storyBankProvider = FutureProvider<List<Story>>((ref) async {
  final raw = await rootBundle.loadString('assets/stories/stories.json');
  final j = jsonDecode(raw) as Map<String, dynamic>;
  // The shelf states the length of the clip that plays, and that number is
  // read from the audio by scripts/audio_lengths.py, never typed in by hand.
  final lengths = jsonDecode(
          await rootBundle.loadString('assets/stories/audio_lengths.json'))
      as Map<String, dynamic>;
  final seconds = (lengths['seconds'] as Map<String, dynamic>)
      .map((id, value) => MapEntry(id, (value as num).toInt()));
  // A story read in more than one clip carries its parts here, in play order,
  // with each part's length: the reader sums them so the scrubber and the label
  // show the whole reading rather than the clip that happens to be playing.
  final parts = ((lengths['parts'] as Map<String, dynamic>?) ?? const {})
      .map((id, value) => MapEntry(id, [
            for (final seconds in value as List) (seconds as num).toInt(),
          ]));
  return (j['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .map((story) => story.withAudio(
            seconds[story.id],
            parts: parts[story.id]?.length ?? 1,
            partSeconds: parts[story.id] ?? const <int>[],
          ))
      .toList();
});

/// Picks the story a reader has not opened yet, rotating through the bank so
/// "tonight's story" never repeats until the bank is used up.
Story pickStory(List<Story> all, List<String> readIds, int minutes) {
  final pool = all.where((s) => s.lengthMinutes == minutes).toList();
  if (pool.isEmpty) return all.first;
  final unread = pool.where((s) => !readIds.contains(s.id)).toList();
  if (unread.isEmpty) return pool.first;
  final seed = DateTime.now().day % unread.length;
  return unread[seed];
}

Story? storyById(List<Story> all, String id) {
  for (final s in all) {
    if (s.id == id) return s;
  }
  return null;
}
