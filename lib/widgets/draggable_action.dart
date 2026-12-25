import 'package:flutter/material.dart';

import '../quick_action.dart';
import 'action_icon.dart';
import 'bar_style.dart';

/// Lets [child] be picked up with a long press.
class DraggableAction extends StatelessWidget {
  const DraggableAction({super.key, required this.action, required this.child});

  final QuickAction action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LongPressDraggable<QuickAction>(
      data: action,
      delay: const Duration(milliseconds: 300),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      // Centered on the finger.
      feedback: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Material(
          color: accentColor,
          elevation: 6,
          shape: const CircleBorder(),
          child: SizedBox.square(dimension: 60, child: Center(child: ActionIcon(action))),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: child),
      child: child,
    );
  }
}
