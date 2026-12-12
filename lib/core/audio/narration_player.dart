import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../config/narration_config.dart';

/// Narration state for one story.
class NarrationState {
  const NarrationState({
    this.available = false,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.error = false,
  });

  final bool available;
  final bool playing;
  final Duration position;
  final Duration duration;
  final bool error;

  double get progress => duration.inMilliseconds == 0
      ? 0
      : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

  NarrationState copyWith({
    bool? available,
    bool? playing,
    Duration? position,
    Duration? duration,
    bool? error,
  }) =>
      NarrationState(
        available: available ?? this.available,
        playing: playing ?? this.playing,
        position: position ?? this.position,
        duration: duration ?? this.duration,
        error: error ?? this.error,
      );
}

/// Plays the bundled narration for a story.
///
/// The audio session is configured for spoken playback, so the story keeps
/// playing with the screen off. A story with no audio file reports
/// `available: false` and the reader hides the controls instead of failing.
class NarrationController extends Notifier<NarrationState> {
  AudioPlayer? _player;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  @override
  NarrationState build() => const NarrationState();

  Future<void> load(String storyId) async {
    await _disposePlayer();
    final player = AudioPlayer();
    _player = player;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
    } catch (_) {
      // Session configuration is best effort; playback still works without it.
    }
    for (final asset in [
      NarrationConfig.m4aPath(storyId),
      NarrationConfig.oggPath(storyId),
    ]) {
      try {
        await player.setAsset(asset);
        _posSub =
            player.positionStream.listen((p) => state = state.copyWith(position: p));
        _durSub = player.durationStream.listen(
            (d) => state = state.copyWith(duration: d ?? Duration.zero));
        _stateSub = player.playerStateStream.listen((s) {
          state = state.copyWith(
            playing:
                s.playing && s.processingState != ProcessingState.completed,
            position: player.position,
          );
        });
        state = state.copyWith(
          available: true,
          duration: player.duration ?? Duration.zero,
          error: false,
        );
        return;
      } catch (_) {
        // Try the next container: iOS needs m4a, Android is happy with both.
      }
    }
    state = const NarrationState(available: false);
  }

  Future<void> toggle() async {
    final player = _player;
    if (player == null) return;
    if (player.playing) {
      await player.pause();
    } else {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      }
      await player.play();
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
