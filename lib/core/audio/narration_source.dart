import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/narration_config.dart';

enum NarrationSourceKind { asset, cache }

/// Where a story's narration was found.
class NarrationSource {
  const NarrationSource(this.kind, this.path);

  final NarrationSourceKind kind;
  final String path;
}

typedef NarrationProgress = void Function(double fraction);

/// Finds a story's narration: bundled first, then the local cache, then one
/// download that lands in the cache for next time. Returns null when there is
/// nothing to play, so the reader can say so instead of showing a dead player.
class NarrationResolver {
  NarrationResolver({
    AssetBundle? bundle,
    http.Client? client,
    Future<Directory> Function()? cacheDirectory,
    Set<String>? bundled,
    this.remoteBaseUrl = NarrationConfig.remoteBaseUrl,
  })  : _bundle = bundle ?? rootBundle,
        _client = client ?? http.Client(),
        _cacheDirectory = cacheDirectory ?? _defaultCacheDirectory {
    _bundled = bundled;
  }

  final AssetBundle _bundle;
  final http.Client _client;
  final Future<Directory> Function() _cacheDirectory;
  final String remoteBaseUrl;
  Set<String>? _bundled;

  static Future<Directory> _defaultCacheDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/${NarrationConfig.cacheFolder}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<NarrationSource?> resolve(
    String storyId, {
    NarrationProgress? onProgress,
  }) async {
    final asset = NarrationConfig.assetPath(storyId);
    if (await _isBundled(asset)) {
      return NarrationSource(NarrationSourceKind.asset, asset);
    }

    final dir = await _cacheDirectory();
    final file = File('${dir.path}/${NarrationConfig.fileName(storyId)}');
    if (await file.exists() && await file.length() > 0) {
      return NarrationSource(NarrationSourceKind.cache, file.path);
    }

    if (remoteBaseUrl.isEmpty) return null;

    try {
      final request = http.Request('GET', Uri.parse(NarrationConfig.remoteUrl(storyId)));
      final response = await _client.send(request);
      if (response.statusCode != 200) return null;
      final total = response.contentLength ?? 0;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call((received / total).clamp(0.0, 1.0));
      }
      await sink.flush();
      await sink.close();
      if (received == 0) return null;
      onProgress?.call(1);
      return NarrationSource(NarrationSourceKind.cache, file.path);
    } catch (_) {
      if (await file.exists()) await file.delete();
      return null;
    }
  }

  Future<bool> _isBundled(String asset) async {
    final bundled = _bundled ??= await _readBundledAssets();
    return bundled.contains(asset);
  }

  Future<Set<String>> _readBundledAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      return manifest.listAssets().toSet();
    } catch (_) {
      return const <String>{};
    }
  }
}

final narrationResolverProvider = Provider<NarrationResolver>(
  (ref) => NarrationResolver(),
);
