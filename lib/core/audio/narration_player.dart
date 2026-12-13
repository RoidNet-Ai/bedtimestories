import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import 'narration_source.dart';
import 'story_timeline.dart';

/// Where a story's narration is in its life cycle.
enum NarrationPhase {
  /// Nothing asked for yet.
  idle,

  /// Looking for the file, or downloading it for the first time.
  loading,

  /// A player is loaded and ready.
  ready,

  /// No narration for this story: no bundled file and no download available.
  unavailable,
}

/// Narration state for one story.
class NarrationState {
  const NarrationState({
    this.phase = NarrationPhase.idle,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.downloadProgress = 0,
  });

  final NarrationPhase phase;
  final bool playing;
  final Duration position;
  final Duration duration;

  /// 0..1 while a first-time download runs; 0 when it is not downloading.
  final double downloadProgress;

  bool get available => phase == NarrationPhase.ready;
  bool get loading => phase == NarrationPhase.loading;

  double get progress => duration.inMilliseconds == 0
      ? 0
      : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

  NarrationState copyWith({
    NarrationPhase? phase,
    bool? playing,
    Duration? position,
    Duration? duration,
    double? downloadProgress,
  }) =>
      NarrationState(
        phase: phase ?? this.phase,
        playing: playing ?? this.playing,
        position: position ?? this.position,
        duration: duration ?? this.duration,
        downloadProgress: downloadProgress ?? this.downloadProgress,
      );
}

/// Plays a story's narration.
///
/// The audio session is configured for spoken playback, so the story keeps
/// playing with the screen off. Bundled clips start instantly; a story whose
/// clip is not bundled is downloaded once, on first open, and cached. While
/// that happens the reader shows a disabled control, never a broken player.
class NarrationController extends Notifier<NarrationState> {
  AudioPlayer? _player;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  int _loadToken = 0;

  /// The story clock, built from the parts' lengths. Empty when they are not
  /// known, in which case the player's own position and duration are used.
  StoryTimeline _timeline = StoryTimeline(const <Duration>[]);

  /// Story time for a position inside the clip at [index].
  Duration _storyPosition(int index, Duration within) =>
      _timeline.isEmpty ? within : _timeline.at(index, within);

  @override
  NarrationState build() => const NarrationState();

  Future<void> load(String storyId, {List<int> partSeconds = const <int>[]}) async {
    final token = ++_loadToken;
    await _disposePlayer();
    state = const NarrationState(phase: NarrationPhase.loading);
    _timeline = StoryTimeline(
        [for (final seconds in partSeconds) Duration(seconds: seconds)]);
    final parts = partSeconds.isEmpty ? 1 : partSeconds.length;

    List<NarrationSource> sources;
    try {
      sources = await ref.read(narrationResolverProvider).resolveParts(
        storyId,
        parts,
        onProgress: (fraction) {
          if (token == _loadToken) {
            state = state.copyWith(downloadProgress: fraction);
          }
        },
      );
    } catch (_) {
      sources = const <NarrationSource>[];
    }
    if (token != _loadToken) return;

    if (sources.isEmpty) {
      state = const NarrationState(phase: NarrationPhase.unavailable);
      return;
    }

    final player = AudioPlayer();
    _player = player;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
    } catch (_) {
      // Session configuration is best effort; playback still works without it.
    }

    try {
      // One story, one player: the parts are a playlist, so position and
      // duration are the whole reading's, and seeking crosses a part boundary
      // without the reader knowing a boundary was there.
      final loaded = await player.setAudioSources(
        [
          for (final source in sources)
            switch (source.kind) {
              NarrationSourceKind.asset => AudioSource.asset(source.path),
              NarrationSourceKind.cache => AudioSource.file(source.path),
            }
        ],
      );
      if (token != _loadToken) {
        await player.dispose();
        return;
      }
      // The player reports the clip that is playing now. The reader reports the
      // story: one position from the first clip's start, one total summed over
      // every clip, so neither number moves at a part boundary.
      _posSub = player.positionStream.listen((p) {
        state = state.copyWith(
          position: _storyPosition(player.currentIndex ?? 0, p),
          duration: _timeline.isEmpty ? state.duration : _timeline.total,
        );
        _logClock('position');
      });
      _durSub = player.durationStream.listen((d) => state = state.copyWith(
            duration: _timeline.isEmpty ? (d ?? Duration.zero) : _timeline.total,
          ));
      _stateSub = player.playerStateStream.listen((s) {
        state = state.copyWith(
          playing: s.playing && s.processingState != ProcessingState.completed,
          position: _storyPosition(player.currentIndex ?? 0, player.position),
        );
      });
      state = NarrationState(
        phase: NarrationPhase.ready,
        duration: _timeline.isEmpty ? (loaded ?? Duration.zero) : _timeline.total,
      );
      _logClock('loaded');
    } catch (_) {
      state = const NarrationState(phase: NarrationPhase.unavailable);
    }
  }

  /// Play and pause ease in and out over a few hundred milliseconds, so a
  /// story starts the way a voice does, without a click or a hard cut.
  static const Duration _fade = Duration(milliseconds: 320);
  static const int _fadeSteps = 8;

  Future<void> toggle() async {
    final player = _player;
    if (player == null) return;
    if (player.playing) {
      await _ramp(player, from: player.volume, to: 0);
      await player.pause();
      await player.setVolume(1);
    } else {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      }
      await player.setVolume(0);
      unawaited(player.play());
      await _ramp(player, from: 0, to: 1);
    }
  }

  Future<void> _ramp(
    AudioPlayer player, {
    required double from,
    required double to,
  }) async {
    final step = Duration(
        microseconds: _fade.inMicroseconds ~/ _fadeSteps);
    for (var i = 1; i <= _fadeSteps; i++) {
      if (_player != player) return;
      final value = from + (to - from) * (i / _fadeSteps);
      await player.setVolume(value.clamp(0.0, 1.0));
      await Future<void>.delayed(step);
    }
  }

  /// Seek in story time: the position is measured from the start of the first
  /// clip, and is translated into the clip it lands in and the offset inside it.
  Future<void> seek(Duration position) async {
    final player = _player;
    if (player == null) return;
    if (_timeline.isEmpty) {
      await player.seek(position);
      return;
    }
    final at = _timeline.locate(position);
    await player.seek(at.within, index: at.index);
  }

  /// Print the pair the label shows, so a device run can be checked from its
  /// log instead of by reading twenty-five-pixel digits off a screenshot.
  int _loggedSecond = -1;

  void _logClock(String when) {
    if (!kDebugMode) return;
    final s = state;
    // Once a second is enough to read a clock by, and a line per position tick
    // would bury the two lines that matter at the boundary.
    if (when == 'position' && s.position.inSeconds == _loggedSecond) return;
    _loggedSecond = s.position.inSeconds;
    debugPrint('NARRATION $when '
        'position=${s.position.inSeconds}s duration=${s.duration.inSeconds}s '
        'label=${_clockText(s.position)} / ${_clockText(s.duration)}');
  }

  static String _clockText(Duration d) {
    final m = d.inMinutes;
    final sec = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  Future<void> stop() async {
    await _player?.stop();
  }

  Future<void> _disposePlayer() async {
    await _posSub?.cancel();
    await _durSub?.cancel();
    await _stateSub?.cancel();
    await _player?.dispose();
    _player = null;
    _timeline = StoryTimeline(const <Duration>[]);
    _posSub = null;
    _durSub = null;
    _stateSub = null;
  }
}

final narrationProvider = NotifierProvider<NarrationController, NarrationState>(
    NarrationController.new);
