import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import 'narration_source.dart';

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

  @override
  NarrationState build() => const NarrationState();

  Future<void> load(String storyId, {int parts = 1}) async {
    final token = ++_loadToken;
    await _disposePlayer();
    state = const NarrationState(phase: NarrationPhase.loading);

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
      _posSub =
          player.positionStream.listen((p) => state = state.copyWith(position: p));
      _durSub = player.durationStream.listen(
          (d) => state = state.copyWith(duration: d ?? Duration.zero));
      _stateSub = player.playerStateStream.listen((s) {
        state = state.copyWith(
          playing: s.playing && s.processingState != ProcessingState.completed,
          position: player.position,
        );
      });
      state = NarrationState(
        phase: NarrationPhase.ready,
        duration: loaded ?? Duration.zero,
      );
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

  Future<void> seek(Duration position) async {
    await _player?.seek(position);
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
    _posSub = null;
    _durSub = null;
    _stateSub = null;
  }
}

final narrationProvider = NotifierProvider<NarrationController, NarrationState>(
    NarrationController.new);
