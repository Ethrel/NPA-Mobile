import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../quick_action.dart';

/// The icon for an action, or a generic one if the Agent added a new hotkey.
class ActionIcon extends StatelessWidget {
  const ActionIcon(this.action, {super.key});

  final QuickAction action;

  static const _color = Colors.white;

  @override
  Widget build(BuildContext context) {
    final info = action.info;
    if (info.svg case final svg?) {
      return SvgPicture.asset(
        'icons/$svg.svg',
        width: 24,
        height: 24,
        colorFilter: const ColorFilter.mode(_color, BlendMode.srcIn),
      );
    }
    final icon = Icon(info.icon, color: _color, size: 24);
    if (info.sign == null) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -7,
          bottom: -5,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: _color, shape: BoxShape.circle),
            child: Icon(info.sign, size: 13, color: Colors.black),
          ),
        ),
      ],
    );
  }
}
