/// Something a quick action button can do: usually trigger an Agent hotkey.
class QuickAction {
  const QuickAction(this.label, this.hotkey);

  /// Handled by the app, so it has no hotkey.
  static const refresh = QuickAction('Refresh', null);

  /// What's on the bar until the player changes it.
  static const defaults = [
    QuickAction('Open Options', 'ctrl+`'),
    refresh,
    QuickAction('Colours', 'ctrl+a'),
    QuickAction('Timebase', '%'),
  ];

  /// The Agent's name for the action.
  final String label;

  /// The Agent hotkey to trigger, or null for [refresh].
  final String? hotkey;

  /// Whether the bar hides after use. False for actions you tap repeatedly.
  bool get closesBar => !_repeatable.contains(label) && !label.startsWith('Time Machine:');

  /// Whether this creates a report, which the Agent only shows once its UI is
  /// opened.
  bool get isReport => _reports.contains(label);

  static const _repeatable = {
    'Timebase',
    '- Territory Brightness',
    '+ Territory Brightness',
    '- Rulers',
    '+ Rulers',
    '- Handicap',
    '+ Handicap',
  };

  static const _reports = {
    'Accounting',
    'Activity',
    'All Combats',
    'API Keys',
    'Combat Activity',
    'Economists',
    'Empires',
    'Fleets (filtered)',
    'Fleets (long)',
    'Fleets (short)',
    'Formal Alliances',
    'Home Planets',
    'Ownership',
    'Research',
    'Stars',
    'Trade Activity',
    'Trading',
  };

  /// Reads the list made by [toJson] or npam_inject.js, skipping bad entries.
  static List<QuickAction> listFromJson(Object? json) => [
        if (json is List)
          for (final entry in json)
            if (entry case {'label': final String label, 'hotkey': final String? hotkey}
                when label.isNotEmpty && (hotkey != null || label == refresh.label))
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
