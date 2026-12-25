import 'package:flutter/material.dart';

/// The buttons shown on the quick action bar, in display order.
enum QuickAction {
  npaOptions('NPA Options', Icons.settings_applications, hotkey: 'ctrl+`'),
  refresh('Refresh', Icons.refresh),
  colours('Colours', Icons.palette, hotkey: 'ctrl+a'),
  timebase('Timebase', Icons.schedule, hotkey: '%', closesBar: false);

  const QuickAction(this.label, this.icon, {this.hotkey, this.closesBar = true});

  final String label;
  final IconData icon;

  /// The Agent hotkey to trigger, or null if the app handles the action itself.
  final String? hotkey;

  /// Whether the bar hides after use. False for actions you tap repeatedly.
  final bool closesBar;
}
