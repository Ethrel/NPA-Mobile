import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The game on the screen.
class OpenGame {
  const OpenGame({required this.id, required this.url, required this.name, this.key, this.hasApi = true});

  /// Reads the message from find_game.js. Null if the game hasn't loaded.
  static OpenGame? fromJson(String json) => switch (jsonDecode(json)) {
        {
          'id': final String id,
          'url': final String url,
          'name': final String name,
          'key': final String? key,
          'hasApi': final bool hasApi,
        } =>
          OpenGame(id: id, url: url, name: name, key: key, hasApi: hasApi),
        _ => null,
      };

  final String id;
  final String url;
  final String name;

  /// The player's own API key, or null if the Agent doesn't know one.
  final String? key;

  /// Whether the game allows API keys at all.
  final bool hasApi;
}

/// A game with alerts turned on.
class WatchedGame {
  const WatchedGame({required this.id, required this.url, required this.name, this.lastCheck, this.stopped = false});

  WatchedGame.fromMap(Map<Object?, Object?> map)
      : id = map['id']! as String,
        url = map['url']! as String,
        name = map['name']! as String,
        lastCheck = switch (map['lastCheck']) {
          final int time => DateTime.fromMillisecondsSinceEpoch(time),
          _ => null,
        },
        stopped = map['stopped']! as bool;

  final String id;
  final String url;
  final String name;
  final DateTime? lastCheck;

  /// Whether checks have stopped because the game refused the API key.
  final bool stopped;
}

/// Controls the attack alerts, which Android runs even while the app is
/// closed. Keep in step with MainActivity.kt.
class AttackAlerts {
  AttackAlerts({required ValueChanged<String> onOpen}) {
    if (!isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') onOpen(call.arguments as String);
    });
  }

  static const _channel = MethodChannel('npa_mobile/alerts');

  static bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  /// The page of the game whose alert started the app, if one did.
  static Future<String?> openedGame() async => isSupported ? _channel.invokeMethod('openedGame') : null;

  Future<List<WatchedGame>> games() async => [
        for (final game in await _channel.invokeListMethod<Map<Object?, Object?>>('games') ?? const [])
          WatchedGame.fromMap(game),
      ];

  /// Whether alerts are on for the game page at [url]. The app leaves the API
  /// key alone otherwise.
  Future<bool> areOnFor(String url) async {
    if (!isSupported) return false;
    final path = Uri.parse(url).path;
    return (await games()).any((game) => Uri.parse(game.url).path == path);
  }

  /// Asks for permission if needed, and returns whether alerts can be shown.
  Future<bool> requestPermission() async => await _channel.invokeMethod('requestPermission') as bool;

  /// Opens Android's notification settings for the app.
  Future<void> openSettings() => _channel.invokeMethod('openSettings');

  /// Whether the app's battery use is set to Unrestricted. Without it, some
  /// phones freeze the app soon after it's closed, which stops the checks.
  Future<bool> isUnrestricted() async => await _channel.invokeMethod('isUnrestricted') as bool;

  /// Opens Android's battery settings for the app.
  Future<void> openBatterySettings() => _channel.invokeMethod('openBatterySettings');

  /// Throws a [PlatformException] with the code `key` if the game refuses the
  /// key, or another code if it can't be reached.
  Future<void> turnOn(OpenGame game) =>
      _channel.invokeMethod('turnOn', {'id': game.id, 'url': game.url, 'key': game.key});

  Future<void> turnOff(String id) => _channel.invokeMethod('turnOff', {'id': id});

  /// Keeps alerts working when the player makes a new key. Does nothing if
  /// they're off for this game.
  void keepKey(OpenGame game) {
    if (!isSupported || game.key == null) return;
    unawaited(_channel.invokeMethod<void>('changeKey', {'id': game.id, 'key': game.key}).catchError(
        (Object error) => debugPrint("Couldn't update the API key: $error"),
        test: (error) => error is PlatformException));
  }
}
