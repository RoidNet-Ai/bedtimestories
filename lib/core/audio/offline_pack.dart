import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/story.dart';
import 'narration_source.dart';

/// What the library knows about reading with no connection.
///
/// Twenty of the stories ship inside the app. The rest are downloaded, one on
/// first open or all at once from the library, so a parent can prepare the
/// device before a flight instead of finding the gap at 30,000 feet.
class OfflinePackState {
  const OfflinePackState({
    this.ready = const <String>{},
    this.scanning = true,
    this.downloading = false,
    this.done = 0,
    this.total = 0,
    this.missing = 0,
    this.withClips = 0,
    this.failed = const <String>[],
  });

  /// Stories that will play with the radio off: bundled, or every clip cached.
  final Set<String> ready;
  final bool scanning;
  final bool downloading;

  /// Stories in this pass, not in the whole bank: a parent watching a bar wants
  /// to see it move, so the denominator is the work being done.
  final int done;
  final int total;

  /// Stories that still need a connection the first time they are opened.
  final int missing;

  /// Stories in the bank that have a clip at all. Zero means there is nothing
  /// to say about offline, and the library says nothing.
  final int withClips;

  /// Stories that could not be fetched. They are named so a parent knows which
  /// ones will need a connection rather than being told "something failed".
  final List<String> failed;

  /// Nothing is left to prepare: every story in the bank is on the device.
  bool get complete => !scanning && !downloading && missing == 0;

  OfflinePackState copyWith({
    Set<String>? ready,
    bool? scanning,
    bool? downloading,
    int? done,
    int? total,
    int? missing,
    int? withClips,
    List<String>? failed,
  }) =>
      OfflinePackState(
        ready: ready ?? this.ready,
        scanning: scanning ?? this.scanning,
        downloading: downloading ?? this.downloading,
        done: done ?? this.done,
        total: total ?? this.total,
        missing: missing ?? this.missing,
        withClips: withClips ?? this.withClips,
        failed: failed ?? this.failed,
      );
}

class OfflinePack extends Notifier<OfflinePackState> {
  /// Story ids already asked about, so a rebuild does not re-stat every file.
  final Map<String, bool> _known = <String, bool>{};

  @override
  OfflinePackState build() => const OfflinePackState();

  NarrationResolver get _resolver => ref.read(narrationResolverProvider);

  static int _parts(Story story) =>
      story.audioPartSeconds.isEmpty ? 1 : story.audioPartSeconds.length;

  /// Reads what is already on the device. Cheap: it only stats files.
  Future<void> scan(List<Story> stories) async {
    if (state.downloading) return;
    final ready = <String>{};
    var withClips = 0;
    for (final story in stories) {
      if (story.audioSeconds == null) continue;
      withClips++;
      final known = _known[story.id];
      // A device that cannot be read is treated as "not downloaded yet", which
      // shows the button: the worst case is a button that offers work already
      // done, never a shelf that claims to be ready when it is not.
      var isReady = known ?? false;
      if (known == null) {
        try {
          isReady = await _resolver.isReadyOffline(story.id, _parts(story));
        } catch (_) {
          isReady = false;
        }
      }
      _known[story.id] = isReady;
      if (isReady) ready.add(story.id);
    }
    state = state.copyWith(
      ready: ready,
      scanning: false,
      done: ready.length,
      total: 0,
      missing: withClips - ready.length,
      withClips: withClips,
    );
  }

  /// Fetches every story that is not ready yet, one at a time, so the bar
  /// moves and a parent can stop by leaving the screen.
  Future<void> downloadRest(List<Story> stories) async {
    if (state.downloading) return;
    final missing = [
      for (final story in stories)
        if (story.audioSeconds != null && !state.ready.contains(story.id)) story,
    ];
    if (missing.isEmpty) return;
    state = state.copyWith(
        downloading: true, done: 0, total: missing.length, failed: const []);
    final ready = {...state.ready};
    final failed = <String>[];
    var done = 0;
    for (final story in missing) {
      try {
        final parts = await _resolver.resolveParts(story.id, _parts(story));
        if (parts.isEmpty) {
          failed.add(story.id);
          _known[story.id] = false;
        } else {
          ready.add(story.id);
          _known[story.id] = true;
        }
      } catch (_) {
        failed.add(story.id);
        _known[story.id] = false;
      }
      done++;
      state = state.copyWith(ready: {...ready}, done: done, failed: [...failed]);
    }
    state = state.copyWith(
        downloading: false,
        total: 0,
        done: ready.length,
        missing: failed.length);
  }
}

final offlinePackProvider =
    NotifierProvider<OfflinePack, OfflinePackState>(OfflinePack.new);
