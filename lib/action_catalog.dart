import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'action_info.dart';
import 'attack_alerts.dart';
import 'preferences.dart';
import 'quick_action.dart';

/// Which quick actions exist, and which ones the player put on the bar.
class ActionCatalog extends ChangeNotifier {
  ActionCatalog(this._preferences) : _pinned = _load(_preferences) ?? [...QuickAction.defaults];

  /// The most buttons that still fit across a phone at a tappable size.
  static const int maxPinned = 6;

  /// The Agent's own list of buttons, which the tray replaces.
  static const _hidden = {'Controls'};

  final Preferences _preferences;
  List<QuickAction> _pinned;
  List<QuickAction> _available = _sort([...QuickAction.defaults, if (AttackAlerts.isSupported) QuickAction.attackAlerts]);

  /// The actions on the bar, in order.
  List<QuickAction> get pinned => List.unmodifiable(_pinned);

  /// Every action, whether or not it's on the bar, in the tray's order.
  List<QuickAction> get available => List.unmodifiable(_available);

  /// Whether a game has told the app which actions it offers.
  bool get isLoaded => _loaded;
  bool _loaded = false;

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
      QuickAction.now,
      if (AttackAlerts.isSupported) QuickAction.attackAlerts,
      for (final action in found)
        if (!_hidden.contains(action.label)) action,
    ];
    _sort(_available);
    _loaded = true;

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

  /// By group, then in the order of [ActionInfo]'s table. Unknown ones keep the
  /// Agent's order.
  static List<QuickAction> _sort(List<QuickAction> actions) {
    final positions = {for (final (index, action) in actions.indexed) action: index};
    int compare(QuickAction a, QuickAction b) {
      final byGroup = a.info.group.index.compareTo(b.info.group.index);
      if (byGroup != 0) return byGroup;
      final byTable = ActionInfo.orderOf(a.label).compareTo(ActionInfo.orderOf(b.label));
      return byTable != 0 ? byTable : positions[a]!.compareTo(positions[b]!);
    }

    return actions..sort(compare);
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
