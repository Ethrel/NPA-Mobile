import 'action_info.dart';

/// Something a quick action button can do: usually trigger an Agent hotkey.
class QuickAction {
  const QuickAction(this.label, this.hotkey);

  /// Handled by the app, so it has no hotkey.
  static const refresh = QuickAction('Refresh', null);

  /// Leaves the Time Machine. The Agent can't step back from the future, but
  /// reloading the game returns to the present.
  static const now = QuickAction('Time Machine: Now', null);

  /// Opens the app's own attack alert settings.
  static const attackAlerts = QuickAction('Attack Alerts', null);

  /// The actions the app does itself.
  static const _builtIn = [refresh, now, attackAlerts];

  /// What's on the bar until the player changes it.
  static const defaults = [
    QuickAction('Open Options', 'ctrl+`'),
    refresh,
    QuickAction('Colours', 'ctrl+a'),
    QuickAction('Timebase', '%'),
  ];

  /// The Agent's name for the action.
  final String label;

  /// The Agent hotkey to trigger, or null if the app does it itself.
  final String? hotkey;

  ActionInfo get info => ActionInfo.of(label);

  /// The name to show the player.
  String get name => info.name ?? label;

  /// Whether the player's [search] matches this action.
  bool matches(String search) {
    final words = '$label $name ${info.group.title}'.toLowerCase();
    return search.toLowerCase().split(' ').every(words.contains);
  }

  /// Reads the list made by [toJson] or npam_inject.js, skipping bad entries.
  static List<QuickAction> listFromJson(Object? json) => [
        if (json is List)
          for (final entry in json)
            if (entry case {'label': final String label, 'hotkey': final String? hotkey}
                when label.isNotEmpty && (hotkey != null || _builtIn.any((action) => action.label == label)))
              QuickAction(label, hotkey),
      ];

  Map<String, String?> toJson() => {'label': label, 'hotkey': hotkey};

  @override
  bool operator ==(Object other) => other is QuickAction && other.label == label && other.hotkey == hotkey;

  @override
  int get hashCode => Object.hash(label, hotkey);

  @override
  String toString() => 'QuickAction($label, $hotkey)';
}
