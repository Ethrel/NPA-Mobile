import 'package:flutter/material.dart';

/// The sections of the tray, in order.
enum ActionGroup {
  time('Time Machine'),
  map('Map'),
  reports('Reports'),
  routes('Routes'),
  data('Shared data'),
  agent('Agent'),
  other('Other');

  const ActionGroup(this.title);

  final String title;
}

/// How the app presents one of the Agent's actions.
class ActionInfo {
  const ActionInfo(this.group, this.icon,
      {this.name, this.svg, this.sign, this.staysOpen = false, this.copies = false});

  const ActionInfo.report(this.icon, {this.svg})
      : group = ActionGroup.reports,
        name = null,
        sign = null,
        staysOpen = false,
        copies = false;

  final ActionGroup group;
  final IconData icon;

  /// A shorter name than the Agent's, where the group makes it clear.
  final String? name;

  /// An asset in assets/icons/ to use instead of [icon].
  final String? svg;

  /// A plus or minus drawn on the icon, to tell the two of a pair apart.
  final IconData? sign;

  /// Whether the bar stays open after use, for actions tapped repeatedly or
  /// that change the map behind it.
  final bool staysOpen;

  /// Whether the only result is text on the clipboard.
  final bool copies;

  /// Whether this creates a report, which the Agent only shows once its UI is
  /// opened.
  bool get isReport => group == ActionGroup.reports && !copies;

  /// The info for the action the Agent calls [label].
  static ActionInfo of(String label) => _byLabel[label] ?? _cycleStep(label) ?? _unknown;

  /// Where [label] goes in its group. Unknown ones go last.
  static int orderOf(String label) {
    final index = _order.indexOf(label);
    return index < 0 ? _order.length : index;
  }

  /// A cycle isn't 24 ticks in every game, so neither is the label.
  static ActionInfo? _cycleStep(String label) {
    final ticks = RegExp(r'^Time Machine: ([-+])(\d+) ticks$').firstMatch(label);
    if (ticks == null) return null;
    final back = ticks[1] == '-';
    return ActionInfo(
      ActionGroup.time,
      back ? Icons.fast_rewind : Icons.fast_forward,
      name: '${back ? '−' : '+'}${ticks[2]} ticks',
      svg: ticks[2] != '24' ? null : (back ? 'time_machine/time_back_24' : 'time_machine/time_forward_24'),
      staysOpen: true,
    );
  }

  static const _unknown = ActionInfo(ActionGroup.other, Icons.keyboard);
  static final _order = _byLabel.keys.toList();

  static const _byLabel = {
    // Time Machine
    'Time Machine: Back':
        ActionInfo(ActionGroup.time, Icons.undo, name: 'Back', svg: 'time_machine/time_back', staysOpen: true),
    'Time Machine: Now': ActionInfo(ActionGroup.time, Icons.today, name: 'Now', staysOpen: true),
    'Time Machine: Forward':
        ActionInfo(ActionGroup.time, Icons.redo, name: 'Forward', svg: 'time_machine/time_forward', staysOpen: true),
    'Time Machine: Micro-Back': ActionInfo(ActionGroup.time, Icons.chevron_left, name: '−1 tick', staysOpen: true),
    'Time Machine: Micro-Forward': ActionInfo(ActionGroup.time, Icons.chevron_right, name: '+1 tick', staysOpen: true),

    // Map
    '- Territory Brightness':
        ActionInfo(ActionGroup.map, Icons.brightness_6, name: '− Brightness', sign: Icons.remove, staysOpen: true),
    '+ Territory Brightness':
        ActionInfo(ActionGroup.map, Icons.brightness_6, name: '+ Brightness', sign: Icons.add, staysOpen: true),
    '- Rulers':
        ActionInfo(ActionGroup.map, Icons.straighten, name: '− Rulers', svg: 'ruler/ruler_subtract', staysOpen: true),
    '+ Rulers':
        ActionInfo(ActionGroup.map, Icons.straighten, name: '+ Rulers', svg: 'ruler/ruler_add', staysOpen: true),
    '- Handicap': ActionInfo(ActionGroup.map, Icons.balance, name: '− Handicap', sign: Icons.remove, staysOpen: true),
    '+ Handicap': ActionInfo(ActionGroup.map, Icons.balance, name: '+ Handicap', sign: Icons.add, staysOpen: true),
    'Toggle Territory': ActionInfo(ActionGroup.map, Icons.join_full, name: 'Territory', staysOpen: true),
    'Toggle Map Names': ActionInfo(ActionGroup.map, Icons.text_fields, name: 'Map names', staysOpen: true),
    'Whiteout': ActionInfo(ActionGroup.map, Icons.contrast, staysOpen: true),
    'Timebase': ActionInfo(ActionGroup.map, Icons.schedule, staysOpen: true),
    'Colours': ActionInfo(ActionGroup.map, Icons.palette),

    // Reports
    'Empires': ActionInfo.report(Icons.leaderboard),
    'Home Planets': ActionInfo.report(Icons.public),
    'Stars': ActionInfo.report(Icons.star),
    'Ownership': ActionInfo.report(Icons.flag),
    'Fleets (short)': ActionInfo.report(Icons.rocket),
    'Fleets (long)': ActionInfo.report(Icons.rocket_launch),
    'Fleets (filtered)': ActionInfo.report(Icons.filter_alt),
    'All Combats': ActionInfo.report(Icons.sports_mma, svg: 'combat/swords'),
    'Combat Activity': ActionInfo.report(Icons.electric_bolt, svg: 'combat/explosion'),
    'Generals': ActionInfo.report(Icons.military_tech),
    'Economists': ActionInfo.report(Icons.paid),
    'Accounting': ActionInfo.report(Icons.receipt_long),
    'Research': ActionInfo.report(Icons.science),
    'Trading': ActionInfo.report(Icons.currency_exchange),
    'Trade Activity': ActionInfo.report(Icons.swap_horiz),
    'Activity': ActionInfo.report(Icons.ssid_chart),
    'Formal Alliances': ActionInfo.report(Icons.handshake),
    'Past Games': ActionInfo.report(Icons.history),
    'API Keys': ActionInfo.report(Icons.key),
    'API Key Detail': ActionInfo.report(Icons.manage_search),
    'Summary CSV': ActionInfo(ActionGroup.reports, Icons.table_view, copies: true),
    'Stars CSV': ActionInfo(ActionGroup.reports, Icons.backup_table, copies: true),

    // Routes
    'Toggle Route Planner': ActionInfo(ActionGroup.routes, Icons.route, name: 'Route planner', staysOpen: true),
    'Toggle Invasion Planner':
        ActionInfo(ActionGroup.routes, Icons.gps_fixed, name: 'Invasion planner', staysOpen: true),
    'Lock Route Planner': ActionInfo(ActionGroup.routes, Icons.lock, name: 'Lock route', staysOpen: true),
    'Autoroute': ActionInfo(ActionGroup.routes, Icons.alt_route),
    'Route Enemy': ActionInfo(ActionGroup.routes, Icons.wrong_location),

    // Shared data
    'Merge All': ActionInfo(ActionGroup.data, Icons.merge),
    'Merge User': ActionInfo(ActionGroup.data, Icons.person_add),
    'Next User': ActionInfo(ActionGroup.data, Icons.switch_account),

    // Agent
    'Refresh': ActionInfo(ActionGroup.agent, Icons.refresh),
    'Attack Alerts': ActionInfo(ActionGroup.agent, Icons.notifications_active, name: 'Attack alerts'),
    'Open NPA UI': ActionInfo(ActionGroup.agent, Icons.article, name: 'Last report'),
    'Open Options': ActionInfo(ActionGroup.agent, Icons.settings, name: 'Options'),
    'NPA Menu': ActionInfo(ActionGroup.agent, Icons.menu, name: 'Agent menu'),
    'Hook Empires': ActionInfo(ActionGroup.agent, Icons.view_list, name: 'Agent directory'),
    'Screenshot': ActionInfo(ActionGroup.agent, Icons.photo_camera),
    'Reload NPA': ActionInfo(ActionGroup.agent, Icons.restart_alt, name: 'Reload Agent'),
    'Help': ActionInfo(ActionGroup.agent, Icons.help),
  };
}
