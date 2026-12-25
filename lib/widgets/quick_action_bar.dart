import 'dart:math';

import 'package:flutter/material.dart';

import '../action_catalog.dart';
import '../quick_action.dart';
import 'action_icon.dart';

const _panelColor = Color.fromARGB(255, 25, 28, 65);
const _slideDuration = Duration(milliseconds: 250);

/// A row of round buttons at the bottom of the screen, with a tray above it
/// that holds every other action. Hold and drag to move actions between them.
class QuickActionBar extends StatelessWidget {
  const QuickActionBar({
    super.key,
    required this.catalog,
    required this.visible,
    required this.trayOpen,
    required this.showLabels,
    required this.onTrayToggled,
    required this.onAction,
  });

  final ActionCatalog catalog;
  final bool visible;
  final bool trayOpen;
  final bool showLabels;
  final ValueChanged<bool> onTrayToggled;
  final ValueChanged<QuickAction> onAction;

  static const double _spacing = 5;
  static const double _handleHeight = 28;

  /// Stops the buttons ballooning in landscape and on tablets.
  static const double _maxButtonSize = 96;

  static double _buttonSize(Size screen, int count) =>
      min(_maxButtonSize, (screen.width - (count + 1) * _spacing) / max(count, 1));

  static double _trayHeight(Size screen) => screen.height * 0.4;

  /// The bar's height on [screen] with [count] buttons, when visible.
  static double heightFor(Size screen, int count, {required bool trayOpen}) =>
      _buttonSize(screen, count) + _handleHeight + (trayOpen ? _trayHeight(screen) : 0);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return ClipRect(
      child: AnimatedAlign(
        duration: _slideDuration,
        alignment: Alignment.topCenter,
        heightFactor: visible ? 1 : 0,
        child: ListenableBuilder(
          listenable: catalog,
          builder: (context, _) {
            final pinned = catalog.pinned;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TrayHandle(open: trayOpen, onToggled: onTrayToggled),
                AnimatedContainer(
                  duration: _slideDuration,
                  height: trayOpen ? _trayHeight(screen) : 0,
                  color: _panelColor,
                  child: trayOpen ? _Tray(catalog: catalog, onAction: onAction) : null,
                ),
                _PinnedRow(
                  catalog: catalog,
                  buttonSize: _buttonSize(screen, pinned.length),
                  spacing: _spacing,
                  showLabels: showLabels,
                  onAction: onAction,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Tap it, or swipe it up or down, to open or close the tray.
class _TrayHandle extends StatelessWidget {
  const _TrayHandle({required this.open, required this.onToggled});

  final bool open;
  final ValueChanged<bool> onToggled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: open ? 'Close the tray' : 'More actions',
      excludeSemantics: true,
      onTap: () => onToggled(!open),
      child: GestureDetector(
        onTap: () => onToggled(!open),
        onVerticalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity != 0) onToggled(velocity < 0);
        },
        child: Container(
          width: 72,
          height: QuickActionBar._handleHeight,
          decoration: const BoxDecoration(
            color: _panelColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Icon(open ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up, color: Colors.white),
        ),
      ),
    );
  }
}

class _Tray extends StatelessWidget {
  const _Tray({required this.catalog, required this.onAction});

  final ActionCatalog catalog;
  final ValueChanged<QuickAction> onAction;

  @override
  Widget build(BuildContext context) {
    final actions = catalog.unpinned;
    return DragTarget<QuickAction>(
      onWillAcceptWithDetails: (details) => catalog.pinned.contains(details.data),
      onAcceptWithDetails: (details) => catalog.unpin(details.data),
      builder: (context, incoming, _) => ColoredBox(
        color: incoming.isEmpty ? Colors.transparent : Colors.white12,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              sliver: SliverToBoxAdapter(
                child: Text(
                  actions.isEmpty
                      ? "Open a game to see the rest of the Agent's actions here."
                      : 'Hold and drag to add, remove or reorder buttons.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(8),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 96, mainAxisExtent: 84),
                itemCount: actions.length,
                itemBuilder: (context, index) => _DraggableAction(
                  action: actions[index],
                  child: InkWell(
                    onTap: () => onAction(actions[index]),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ActionIcon(actions[index]),
                        const SizedBox(height: 4),
                        Text(
                          actions[index].label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.15),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinnedRow extends StatelessWidget {
  const _PinnedRow({
    required this.catalog,
    required this.buttonSize,
    required this.spacing,
    required this.showLabels,
    required this.onAction,
  });

  final ActionCatalog catalog;
  final double buttonSize;
  final double spacing;
  final bool showLabels;
  final ValueChanged<QuickAction> onAction;

  @override
  Widget build(BuildContext context) {
    final pinned = catalog.pinned;
    // Dropping between the buttons adds to the end; dropping on one uses its place.
    return DragTarget<QuickAction>(
      onWillAcceptWithDetails: (details) => !catalog.isFull || pinned.contains(details.data),
      onAcceptWithDetails: (details) => catalog.pin(details.data),
      builder: (context, incoming, _) => Container(
        width: pinned.isEmpty ? double.infinity : null,
        height: buttonSize,
        // Always a color: adding one mid-drag would rebuild the buttons and lose the drop.
        color: incoming.isEmpty ? Colors.transparent : Colors.white12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: spacing,
          children: [
            for (final (index, action) in pinned.indexed)
              DragTarget<QuickAction>(
                onWillAcceptWithDetails: (details) => details.data != action,
                onAcceptWithDetails: (details) => catalog.pin(details.data, index),
                builder: (context, incoming, _) => _DraggableAction(
                  action: action,
                  child: _PinnedButton(
                    action: action,
                    size: buttonSize,
                    showLabel: showLabels,
                    highlighted: incoming.isNotEmpty,
                    onTap: () => onAction(action),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PinnedButton extends StatelessWidget {
  const _PinnedButton({
    required this.action,
    required this.size,
    required this.showLabel,
    required this.highlighted,
    required this.onTap,
  });

  final QuickAction action;
  final double size;
  final bool showLabel;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: _panelColor,
        shape: CircleBorder(side: highlighted ? const BorderSide(color: Colors.white, width: 3) : BorderSide.none),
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
                    ActionIcon(action),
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

/// Lets [child] be picked up with a long press.
class _DraggableAction extends StatelessWidget {
  const _DraggableAction({required this.action, required this.child});

  final QuickAction action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = Material(type: MaterialType.transparency, child: child);
    return LongPressDraggable<QuickAction>(
      data: action,
      delay: const Duration(milliseconds: 300),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      // Centered on the finger.
      feedback: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Material(
          color: _panelColor,
          elevation: 6,
          shape: const CircleBorder(side: BorderSide(color: Colors.white54)),
          child: SizedBox.square(dimension: 60, child: Center(child: ActionIcon(action))),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: content),
      child: content,
    );
  }
}
