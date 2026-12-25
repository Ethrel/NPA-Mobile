import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../quick_action.dart';

/// The icon for an action, or a generic one if the Agent added a new hotkey.
class ActionIcon extends StatelessWidget {
  const ActionIcon(this.action, {super.key, this.color = Colors.white});

  final QuickAction action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final svg = _svgs[action.label];
    if (svg != null) {
      return SvgPicture.asset('icons/$svg.svg', width: 24, height: 24, colorFilter: ColorFilter.mode(color, BlendMode.srcIn));
    }
    return Icon(_icons[action.label] ?? _cycleIcon ?? Icons.keyboard, color: color);
  }

  /// A cycle isn't 24 ticks in every game, so neither is the label.
  IconData? get _cycleIcon {
    if (action.label.startsWith('Time Machine: -')) return Icons.fast_rewind;
    if (action.label.startsWith('Time Machine: +')) return Icons.fast_forward;
    return null;
  }

  static const _svgs = {
    '- Handicap': 'handicap/handicap_subtract',
    '+ Handicap': 'handicap/handicap_add',
    '- Rulers': 'ruler/ruler_subtract',
    '+ Rulers': 'ruler/ruler_add',
    'Time Machine: -24 ticks': 'time_machine/time_back_24',
    'Time Machine: +24 ticks': 'time_machine/time_forward_24',
    'Time Machine: Back': 'time_machine/time_back',
    'Time Machine: Forward': 'time_machine/time_forward',
  };

  static const _icons = {
    'Refresh': Icons.refresh,
    '- Territory Brightness': Icons.brightness_4_outlined,
    '+ Territory Brightness': Icons.brightness_4,
    'Accounting': Icons.receipt_long,
    'Activity': Icons.ssid_chart,
    'All Combats': Icons.electric_bolt,
    'API Keys': Icons.api,
    'Colours': Icons.palette,
    'Combat Activity': Icons.sports_mma,
    'Economists': Icons.paid,
    'Empires': Icons.auto_awesome,
    'Fleets (filtered)': Icons.filter_alt,
    'Fleets (long)': Icons.rocket_launch,
    'Fleets (short)': Icons.rocket,
    'Formal Alliances': Icons.groups,
    'Help': Icons.help,
    'Home Planets': Icons.stars,
    'Merge All': Icons.merge,
    'Merge User': Icons.call_merge,
    'Next User': Icons.skip_next,
    'NPA Menu': Icons.menu_open,
    'Open NPA UI': Icons.menu,
    'Open Options': Icons.settings_applications,
    'Ownership': Icons.real_estate_agent,
    'Research': Icons.science,
    'Route Enemy': Icons.route,
    'Stars': Icons.star,
    'Summary CSV': Icons.file_open,
    'Timebase': Icons.schedule,
    'Toggle Territory': Icons.join_full,
    'Trade Activity': Icons.swap_horiz,
    'Trading': Icons.swap_horizontal_circle,
    'Whiteout': Icons.contrast,
  };
}
