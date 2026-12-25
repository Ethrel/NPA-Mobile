import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// The Neptune's Pride Agent files that get injected into the game page.
class AgentAssets {
  const AgentAssets({required this.js, required this.css});

  final String js;
  final String css;
}

/// Downloads the Agent, keeping the last good copy on disk.
///
/// Each load asks the server whether the cached copy is still current, so an unchanged Agent isn't
/// downloaded again, and falls back to that copy if the server can't be reached.
class AgentAssetLoader {
  AgentAssetLoader({
    required this.baseUri,
    required this.cacheDirectory,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    this.firstDownloadTimeout = const Duration(minutes: 1),
  }) : _client = client ?? http.Client();

  final Uri baseUri;
  final Directory cacheDirectory;

  /// How long to wait before using the cached copy.
  final Duration timeout;

  /// How long to wait when there's no cached copy to fall back on.
  final Duration firstDownloadTimeout;
  final http.Client _client;

  Future<AgentAssets>? _pending;

  /// Loads once and shares the result. A failed load is forgotten, so the next
  /// call tries again.
  Future<AgentAssets> load() => _pending ??= _load();

  Future<AgentAssets> _load() async {
    try {
      final [js, css] = await Future.wait([_fetch('intel.js'), _fetch('intel.css')]);
      return AgentAssets(js: js, css: css);
    } catch (error) {
      debugPrint('Could not load the Agent: $error');
      _pending = null;
      rethrow;
    }
  }

  Future<String> _fetch(String name) async {
    final uri = baseUri.resolve(name);
    final file = File('${cacheDirectory.path}/$name.json');
    final cached = await _readCache(file, uri);

    try {
      final etag = cached?.etag;
      final modified = cached?.modified;
      final response = await _client
          .get(uri, headers: {
            if (etag != null) 'If-None-Match': etag,
            // Bitbucket drops the ETag from compressed responses.
            if (etag == null && modified != null) 'If-Modified-Since': modified,
          })
          .timeout(cached == null ? firstDownloadTimeout : timeout);
      if (response.statusCode == HttpStatus.notModified && cached != null) return cached.body;
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }

      final body = utf8.decode(response.bodyBytes);
      await _writeCache(file, {
        'uri': uri.toString(),
        'etag': response.headers['etag'],
        'modified': response.headers['last-modified'],
        'body': body,
      });
      return body;
    } catch (error) {
      if (cached == null) rethrow;
      debugPrint('Using cached $name: $error');
      return cached.body;
    }
  }

  /// Returns null if there's no usable copy for [uri].
  Future<({String? etag, String? modified, String body})?> _readCache(File file, Uri uri) async {
    try {
      final data = jsonDecode(await file.readAsString());
      if (data
          case {
            'uri': final String source,
            'etag': final String? etag,
            'modified': final String? modified,
            'body': final String body,
          }
          when source == uri.toString()) {
        return (etag: etag, modified: modified, body: body);
      }
    } on FileSystemException {
      // Nothing cached yet.
    } on FormatException {
      // Corrupt cache; it gets replaced by the next download.
    }
    return null;
  }

  Future<void> _writeCache(File file, Map<String, String?> entry) async {
    try {
      // Write then rename, so being killed mid-write can't leave half a file.
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(entry), flush: true);
      await temp.rename(file.path);
    } on FileSystemException catch (error) {
      debugPrint('Could not cache ${file.path}: $error');
    }
  }
}
