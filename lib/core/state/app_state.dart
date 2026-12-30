import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider = Provider<SharedPreferences>(
    (_) => throw UnimplementedError('override in main()'));

/// What the app remembers: reading preferences and which stories were opened.
class StoriesProgress {
  const StoriesProgress({
    this.themeCode = 'system',
    this.onboarded = false,
    this.disclaimerAccepted = false,
    this.paywallShown = false,
    this.reviewPromptShown = false,
    this.textScale = 1.0,
    this.readIds = const <String>[],
    this.favoriteIds = const <String>[],
    this.positions = const <String, int>{},
  });

  final String themeCode; // system | light | dark
  final bool onboarded;
  final bool disclaimerAccepted;
  final bool paywallShown;

  /// The automatic rating request fires once, after a finished story, and
  /// never again; the settings button stays as the manual path.
  final bool reviewPromptShown;
  final double textScale; // 1.0 | 1.2 | 1.4
  final List<String> readIds;
  final List<String> favoriteIds;

  /// Where the parent stopped in each story, in seconds, so a story read over
  /// two nights opens where it left off instead of at the first page.
  final Map<String, int> positions;

  StoriesProgress copyWith({
    String? themeCode,
    bool? onboarded,
    bool? disclaimerAccepted,
    bool? paywallShown,
    bool? reviewPromptShown,
    double? textScale,
    List<String>? readIds,
    List<String>? favoriteIds,
    Map<String, int>? positions,
  }) =>
      StoriesProgress(
        themeCode: themeCode ?? this.themeCode,
        onboarded: onboarded ?? this.onboarded,
        disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
        paywallShown: paywallShown ?? this.paywallShown,
        reviewPromptShown: reviewPromptShown ?? this.reviewPromptShown,
        textScale: textScale ?? this.textScale,
        readIds: readIds ?? this.readIds,
        favoriteIds: favoriteIds ?? this.favoriteIds,
        positions: positions ?? this.positions,
      );

  Map<String, dynamic> toJson() => {
        'themeCode': themeCode,
        'onboarded': onboarded,
        'disclaimerAccepted': disclaimerAccepted,
        'paywallShown': paywallShown,
        'reviewPromptShown': reviewPromptShown,
        'textScale': textScale,
        'readIds': readIds,
        'favoriteIds': favoriteIds,
        'positions': positions,
      };

  static StoriesProgress fromJson(Map<String, dynamic> j) => StoriesProgress(
        themeCode: j['themeCode'] as String? ?? 'system',
        onboarded: j['onboarded'] as bool? ?? false,
        disclaimerAccepted: j['disclaimerAccepted'] as bool? ?? false,
        paywallShown: j['paywallShown'] as bool? ?? false,
        reviewPromptShown: j['reviewPromptShown'] as bool? ?? false,
        textScale: (j['textScale'] as num?)?.toDouble() ?? 1.0,
        readIds: (j['readIds'] as List? ?? const []).cast<String>(),
        favoriteIds:
            (j['favoriteIds'] as List? ?? const []).cast<String>(),
        // A progress file written before this key existed simply has no
        // saved places, which is what an empty map means.
        positions: {
          for (final e in (j['positions'] as Map? ?? const {}).entries)
            if (e.value is num) e.key as String: (e.value as num).toInt(),
        },
      );
}

class StoriesNotifier extends Notifier<StoriesProgress> {
  static const _key = 'bedtimestories_progress_v1';

  @override
  StoriesProgress build() {
    final prefs = ref.watch(prefsProvider);
    final raw = prefs.getString(_key);
    if (raw == null) return const StoriesProgress();
    try {
      return StoriesProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const StoriesProgress();
    }
  }

  Future<void> _save() async {
    await ref.read(prefsProvider).setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> setTheme(String code) async {
    state = state.copyWith(themeCode: code);
    await _save();
  }

  Future<void> setTextScale(double scale) async {
    state = state.copyWith(textScale: scale);
    await _save();
  }

  Future<void> setOnboarded() async {
    state = state.copyWith(onboarded: true);
    await _save();
  }

  Future<void> markPaywallShown() async {
    state = state.copyWith(paywallShown: true);
    await _save();
  }

  Future<void> markReviewPromptShown() async {
    if (state.reviewPromptShown) return;
    state = state.copyWith(reviewPromptShown: true);
    await _save();
  }

  Future<void> acceptDisclaimer() async {
    state = state.copyWith(disclaimerAccepted: true);
    await _save();
  }

  Future<void> markRead(String id) async {
    if (state.readIds.contains(id)) return;
    state = state.copyWith(readIds: [...state.readIds, id]);
    await _save();
  }

  /// A parent keeps the two or three stories their child asks for again at
  /// arm's reach, so the shelf can show only those.
  Future<void> toggleFavorite(String id) async {
    final next = [...state.favoriteIds];
    if (!next.remove(id)) next.add(id);
    state = state.copyWith(favoriteIds: next);
    await _save();
  }

  /// Under this, a position is not a place to come back to: it is a tap that
  /// was corrected, or a clip that had only just started.
  static const Duration keepFrom = Duration(seconds: 10);

  Future<void> savePosition(String id, Duration position) async {
    if (position < keepFrom) return;
    state = state.copyWith(
        positions: {...state.positions, id: position.inSeconds});
    await _save();
  }

  Future<void> clearPosition(String id) async {
    if (!state.positions.containsKey(id)) return;
    state = state.copyWith(positions: {...state.positions}..remove(id));
    await _save();
  }

  /// The saved place, or null when there is nothing to return to.
  Duration? savedPosition(String id) {
    final seconds = state.positions[id];
    return seconds == null || seconds <= 0 ? null : Duration(seconds: seconds);
  }

  Future<void> resetAll() async {
    state = const StoriesProgress();
    await _save();
  }
}

final storiesProvider =
    NotifierProvider<StoriesNotifier, StoriesProgress>(StoriesNotifier.new);
