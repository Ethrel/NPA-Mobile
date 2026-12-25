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
        'assets/icons/$svg.svg',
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

/// An action's icon, with its name below or beside it.
class IconAndName extends StatelessWidget {
  const IconAndName({super.key, required this.action, required this.name, this.lines = 2, this.beside = false});

  final QuickAction action;

  /// Null to show only the icon.
  final String? name;
  final int lines;

  /// Whether the name goes beside the icon instead of below it.
  final bool beside;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Flex(
        direction: beside ? Axis.horizontal : Axis.vertical,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ActionIcon(action),
          if (name != null) ...[
            SizedBox.square(dimension: beside ? 8 : 4),
            Flexible(
              flex: beside ? 1 : 0,
              child: Text(
                name!,
                maxLines: lines,
                overflow: TextOverflow.ellipsis,
                textAlign: beside ? TextAlign.start : TextAlign.center,
                // Larger text wouldn't fit by the icon.
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.15),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
