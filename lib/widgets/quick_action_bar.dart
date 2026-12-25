import 'dart:math';

import 'package:flutter/material.dart';

import '../quick_action.dart';

/// A row of round buttons that slides up from the bottom of the screen.
class QuickActionBar extends StatelessWidget {
  const QuickActionBar({super.key, required this.visible, required this.showLabels, required this.onAction});

  final bool visible;
  final bool showLabels;
  final ValueChanged<QuickAction> onAction;

  static const double _spacing = 5;

  /// Stops the buttons ballooning in landscape and on tablets.
  static const double _maxButtonSize = 96;

  /// The button size, and so bar height, that fits every action across [width].
  static double buttonSizeFor(double width) {
    final count = QuickAction.values.length;
    return min(_maxButtonSize, (width - (count + 1) * _spacing) / count);
  }

  @override
  Widget build(BuildContext context) {
    final size = buttonSizeFor(MediaQuery.sizeOf(context).width);
    return ClipRect(
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topCenter,
        heightFactor: visible ? 1 : 0,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _spacing,
          children: [
            for (final action in QuickAction.values)
              _QuickActionButton(action: action, size: size, showLabel: showLabels, onTap: () => onAction(action)),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({required this.action, required this.size, required this.showLabel, required this.onTap});

  final QuickAction action;
  final double size;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: const Color.fromARGB(255, 25, 28, 65),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Icon(action.icon, color: Colors.white),
                    if (showLabel) Text(action.label, style: const TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
