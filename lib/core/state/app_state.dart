import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider = Provider<SharedPreferences>(
    (_) => throw UnimplementedError('override in main()'));

/// What the app remembers: reading preferences and which stories were opened.
class StoriesProgress {
  const StoriesProgress({
    this.themeCode = 'system',
    this.localeCode = 'system',
    this.onboarded = false,
    this.disclaimerAccepted = false,
    this.textScale = 1.0,
    this.readIds = const <String>[],
    this.favoriteIds = const <String>[],
  });

  final String themeCode; // system | light | dark
  final String localeCode; // system | ar | en
  final bool onboarded;
  final bool disclaimerAccepted;
  final double textScale; // 1.0 | 1.2 | 1.4
  final List<String> readIds;
  final List<String> favoriteIds;

  StoriesProgress copyWith({
    String? themeCode,
    String? localeCode,
    bool? onboarded,
    bool? disclaimerAccepted,
    double? textScale,
    List<String>? readIds,
    List<String>? favoriteIds,
  }) =>
      StoriesProgress(
        themeCode: themeCode ?? this.themeCode,
        localeCode: localeCode ?? this.localeCode,
        onboarded: onboarded ?? this.onboarded,
        disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
        textScale: textScale ?? this.textScale,
        readIds: readIds ?? this.readIds,
        favoriteIds: favoriteIds ?? this.favoriteIds,
      );

  Map<String, dynamic> toJson() => {
        'themeCode': themeCode,
        'localeCode': localeCode,
        'onboarded': onboarded,
        'disclaimerAccepted': disclaimerAccepted,
        'textScale': textScale,
        'readIds': readIds,
        'favoriteIds': favoriteIds,
      };

  static StoriesProgress fromJson(Map<String, dynamic> j) => StoriesProgress(
        themeCode: j['themeCode'] as String? ?? 'system',
        localeCode: j['localeCode'] as String? ?? 'system',
        onboarded: j['onboarded'] as bool? ?? false,
        disclaimerAccepted: j['disclaimerAccepted'] as bool? ?? false,
        textScale: (j['textScale'] as num?)?.toDouble() ?? 1.0,
        readIds: (j['readIds'] as List? ?? const []).cast<String>(),
        favoriteIds:
            (j['favoriteIds'] as List? ?? const []).cast<String>(),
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

  Future<void> setLocale(String code) async {
    state = state.copyWith(localeCode: code);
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

  Future<void> resetAll() async {
    state = const StoriesProgress();
    await _save();
  }
}

final storiesProvider =
    NotifierProvider<StoriesNotifier, StoriesProgress>(StoriesNotifier.new);
