import 'package:flutter/material.dart';

import '../action_catalog.dart';
import '../quick_action.dart';
import 'action_icon.dart';
import 'bar_style.dart';
import 'draggable_action.dart';

/// The buttons on the bar. An action dropped here is added where it lands.
class PinnedRow extends StatefulWidget {
  const PinnedRow({
    super.key,
    required this.catalog,
    required this.showLabels,
    required this.compact,
    required this.editing,
    required this.onTap,
  });

  final ActionCatalog catalog;
  final bool showLabels;
  final bool compact;
  final bool editing;
  final ValueChanged<QuickAction> onTap;

  @override
  State<PinnedRow> createState() => _PinnedRowState();
}

class _PinnedRowState extends State<PinnedRow> {
  /// The action held over the bar, and the place it would drop into.
  QuickAction? _held;
  int _place = 0;

  /// On a full bar, a new action replaces the one it's dropped on.
  bool _replaces(QuickAction action) => widget.catalog.isFull && !widget.catalog.pinned.contains(action);

  void _onMove(DragTargetDetails<QuickAction> details) {
    final action = details.data;
    final pinned = widget.catalog.pinned;
    final places = pinned.length + (pinned.contains(action) || _replaces(action) ? 0 : 1);
    final box = context.findRenderObject()! as RenderBox;
    final x = box.globalToLocal(details.offset).dx;
    final place = (x / box.size.width * places).floor().clamp(0, places - 1);
    if (action == _held && place == _place) return;
    setState(() {
      _held = action;
      _place = place;
    });
  }

  void _onDrop(DragTargetDetails<QuickAction> details) {
    _onMove(details);
    final place = _place;
    setState(() => _held = null);
    widget.catalog.pin(details.data, place);
  }

  @override
  Widget build(BuildContext context) {
    return DragTarget<QuickAction>(
      onMove: _onMove,
      onLeave: (_) => setState(() => _held = null),
      onAcceptWithDetails: _onDrop,
      builder: (context, _, __) =>
          LayoutBuilder(builder: (context, constraints) => _buildButtons(constraints.maxWidth)),
    );
  }

  Widget _buildButtons(double width) {
    final pinned = widget.catalog.pinned;
    final held = _held;
    final replaced = held != null && _replaces(held) ? pinned[_place] : null;
    // The bar as it would be after the drop, so the others make room.
    final shown = [...pinned];
    if (held != null && replaced == null) {
      shown
        ..remove(held)
        ..insert(_place, held);
    }
    if (shown.isEmpty) {
      return const Center(
        child: Text('Open the tray and tap Edit to add buttons.', style: TextStyle(color: mutedColor)),
      );
    }
    final buttonWidth = width / shown.length;
    return Stack(
      children: [
        if (held != null && replaced == null)
          AnimatedPositioned(
            key: const ValueKey('gap'),
            duration: barAnimation,
            curve: Curves.easeOutCubic,
            left: _place * buttonWidth,
            width: buttonWidth,
            top: 0,
            bottom: 0,
            child: const _Gap(),
          ),
        for (final action in pinned)
          AnimatedPositioned(
            // Keeps a button's state, and so its drag, while it moves.
            key: ValueKey(action),
            duration: barAnimation,
            curve: Curves.easeOutCubic,
            left: shown.indexOf(action) * buttonWidth,
            width: buttonWidth,
            top: 0,
            bottom: 0,
            child: _PinnedButton(
              action: action,
              showLabel: widget.showLabels,
              compact: widget.compact,
              editing: widget.editing,
              highlighted: action == replaced,
              onTap: () => widget.onTap(action),
            ),
          ),
      ],
    );
  }
}

/// Where a dragged button will land.
class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: raisedColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: mutedColor, width: 2),
        ),
      ),
    );
  }
}

class _PinnedButton extends StatelessWidget {
  const _PinnedButton({
    required this.action,
    required this.showLabel,
    required this.compact,
    required this.editing,
    required this.highlighted,
    required this.onTap,
  });

  final QuickAction action;
  final bool showLabel;
  final bool compact;
  final bool editing;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: editing ? 'Remove ${action.name}' : action.name,
      excludeSemantics: true,
      onTap: onTap,
      child: DraggableAction(
        action: action,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
          child: Material(
            color: highlighted ? accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IconAndName(
                      action: action,
                      name: showLabel ? action.name : null,
                      lines: compact ? 2 : 1,
                      beside: compact,
                    ),
                  ),
                  if (editing)
                    Positioned(
                      top: 2,
                      // Clear of the name, wherever that is.
                      left: compact ? 2 : null,
                      right: compact ? null : 6,
                      child: const Icon(Icons.remove_circle, size: 18, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
