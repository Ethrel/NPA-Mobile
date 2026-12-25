import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'preferences.dart';
import 'quick_action.dart';

/// Which quick actions exist, and which ones the player put on the bar.
class ActionCatalog extends ChangeNotifier {
  ActionCatalog(this._preferences) : _pinned = _load(_preferences) ?? [...QuickAction.defaults];

  /// The most buttons that still fit across a phone at a tappable size.
  static const int maxPinned = 6;

  /// Agent hotkeys that aren't useful as buttons in the app.
  static const _hidden = {'Controls', 'Reload NPA', 'Screenshot'};

  final Preferences _preferences;
  List<QuickAction> _pinned;
  List<QuickAction> _available = const [...QuickAction.defaults];

  /// The actions on the bar, in order.
  List<QuickAction> get pinned => List.unmodifiable(_pinned);

  /// The actions that aren't on the bar.
  List<QuickAction> get unpinned => [
        for (final action in _available)
          if (!_pinned.contains(action)) action,
      ];

  bool get isFull => _pinned.length >= maxPinned;

  /// Replaces the available actions with the [hotkeysJson] found in the game.
  void updateHotkeys(String hotkeysJson) {
    final List<QuickAction> found;
    try {
      found = QuickAction.listFromJson(jsonDecode(hotkeysJson));
    } on FormatException catch (error) {
      debugPrint('Ignored a bad hotkey list: $error');
      return;
    }
    if (found.isEmpty) return;

    _available = [
      QuickAction.refresh,
      for (final action in found)
        if (!_hidden.contains(action.label)) action,
    ];

    // An Agent update can move an action to another hotkey, and some labels
    // depend on the game, such as "Time Machine: -24 ticks".
    final updated = <QuickAction>[];
    for (final pin in _pinned) {
      final current = _available.where((action) => action.label == pin.label).firstOrNull ??
          _available.where((action) => action.hotkey == pin.hotkey).firstOrNull ??
          pin;
      if (!updated.contains(current)) updated.add(current);
    }
    _setPinned(updated);
  }

  /// Puts [action] on the bar at [index], or at the end. Moves it if it's
  /// already there. On a full bar, a new action replaces the one at [index].
  void pin(QuickAction action, [int? index]) {
    final pins = [..._pinned];
    final wasPinned = pins.contains(action);
    if (!wasPinned && isFull) {
      if (index == null) return;
      pins[index] = action;
    } else {
      pins.remove(action);
      pins.insert((index ?? pins.length).clamp(0, pins.length), action);
    }
    _setPinned(pins);
  }

  void unpin(QuickAction action) => _setPinned([..._pinned]..remove(action));

  void _setPinned(List<QuickAction> pins) {
    if (!listEquals(pins, _pinned)) {
      _pinned = pins;
      _preferences.pinnedActions = jsonEncode(pins);
    }
    notifyListeners();
  }

  static List<QuickAction>? _load(Preferences preferences) {
    final saved = preferences.pinnedActions;
    if (saved == null) return null;
    try {
      return QuickAction.listFromJson(jsonDecode(saved)).take(maxPinned).toList();
    } on FormatException {
      return null;
    }
  }
}
