import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/action_info.dart';
import 'package:neptunes_pride_agent_mobile/quick_action.dart';

/// Every action the Agent (v2.2.91) offered in a real game.
const agentActions = [
  ...['Home Planets', 'Screenshot', 'Summary CSV', 'Timebase', 'Fleets (long)', 'Merge All', 'Toggle Territory'],
  ...['Stars', '- Handicap', '+ Handicap', '- Rulers', '+ Rulers', 'Ownership', 'Next User', 'Help', 'Reload NPA'],
  ...['Fleets (filtered)', 'Research', 'Lock Route Planner', 'Toggle Route Planner', 'Autoroute', 'Fleets (short)'],
  ...['Open NPA UI', 'Accounting', 'All Combats', 'Trading', 'API Keys', 'NPA Menu', 'Whiteout', 'Route Enemy'],
  ...['Merge User', 'Combat Activity', 'Time Machine: Back', 'Time Machine: Forward', 'Time Machine: +20 ticks'],
  ...['Toggle Map Names', 'Economists', 'Formal Alliances', '- Territory Brightness', '+ Territory Brightness'],
  ...['Trade Activity', 'Open Options', 'Colours', 'Past Games', 'Toggle Invasion Planner', 'Empires'],
  ...['Time Machine: -20 ticks', 'Generals', 'Activity', 'API Key Detail', 'Stars CSV', 'Hook Empires'],
  ...['Time Machine: Micro-Back', 'Time Machine: Micro-Forward'],
];

void main() {
  test('knows every action the Agent has', () {
    for (final label in agentActions) {
      expect(ActionInfo.of(label).group, isNot(ActionGroup.other), reason: label);
    }
  });

  test('gives every action its own look', () {
    final looks = {
      for (final label in agentActions)
        label: (ActionInfo.of(label).svg ?? ActionInfo.of(label).icon, ActionInfo.of(label).sign)
    };
    expect(looks.values.toSet().length, agentActions.length);
  });

  test('has a file for every custom icon', () {
    for (final label in [...agentActions, 'Time Machine: -24 ticks', 'Time Machine: +24 ticks']) {
      final svg = ActionInfo.of(label).svg;
      if (svg != null) expect(File('assets/icons/$svg.svg').existsSync(), isTrue, reason: label);
    }
  });

  test('opens reports, but not lists that are only copied', () {
    expect(ActionInfo.of('Generals').isReport, isTrue);
    expect(ActionInfo.of('Past Games').isReport, isTrue);
    expect(ActionInfo.of('Stars CSV').isReport, isFalse);
    expect(ActionInfo.of('Timebase').isReport, isFalse);
  });

  test('handles a new action', () {
    expect(ActionInfo.of('Brand new').group, ActionGroup.other);
    expect(ActionInfo.of('Brand new').icon, Icons.keyboard);
    expect(const QuickAction('Brand new', 'z').name, 'Brand new');
  });
}
