import 'dart:math';

import 'package:flutter/material.dart';

import '../action_catalog.dart';
import '../quick_action.dart';
import 'action_tray.dart';
import 'bar_style.dart';
import 'pinned_row.dart';

/// How much of the screen the tray covers. At half, the map stays in view.
enum TraySize { closed, half, full }

/// The player's own buttons at the bottom of the screen, under a tray with
/// everything the Agent can do. When hidden, only the button to show it is left.
class QuickActionBar extends StatefulWidget {
  const QuickActionBar({
    super.key,
    required this.catalog,
    required this.visible,
    required this.tray,
    required this.showLabels,
    required this.onVisibleChanged,
    required this.onTrayChanged,
    required this.onAction,
  });

  final ActionCatalog catalog;
  final bool visible;
  final TraySize tray;
  final bool showLabels;
  final ValueChanged<bool> onVisibleChanged;
  final ValueChanged<TraySize> onTrayChanged;
  final ValueChanged<QuickAction> onAction;

  static const double _handleHeight = 28;
  static const double _rowHeight = 64;

  /// The smallest comfortable size to tap.
  static const double _tapSize = 48;

  /// Whether height is scarce, as on a phone in landscape. The bar is then one
  /// short row, with its handle and names beside the icons.
  static bool _isCompact(BuildContext context) => MediaQuery.sizeOf(context).height < 480;

  static double _rowHeightOf(BuildContext context) => _isCompact(context) ? _tapSize : _rowHeight;

  /// Room for the tick and version that the Agent writes in the corner of the
  /// map. The game's page is at least 480 wide, and shrinks to fit the screen.
  static double _cornerTextHeight(BuildContext context) => 44 * min(1, MediaQuery.sizeOf(context).width / 480);

  /// The height with the tray closed.
  static double heightOf(BuildContext context) =>
      _rowHeightOf(context) + (_isCompact(context) ? 0 : _handleHeight);

  @override
  State<QuickActionBar> createState() => _QuickActionBarState();
}

class _QuickActionBarState extends State<QuickActionBar> {
  final _search = TextEditingController();
  bool _editing = false;

  /// The tray's height while a finger drags it.
  double? _dragHeight;

  @override
  void didUpdateWidget(QuickActionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tray == TraySize.closed && oldWidget.tray != TraySize.closed) {
      _editing = false;
      _search.clear();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  double _heightOf(TraySize size, double space) => switch (size) {
        TraySize.closed => 0,
        TraySize.half => min(max(space * 0.45, 200), space),
        TraySize.full => space,
      };

  void _onDragEnd(DragEndDetails details, double space) {
    final height = _dragHeight;
    if (height == null) return;
    setState(() => _dragHeight = null);
    final velocity = details.primaryVelocity ?? 0;
    // A flick goes to the next size that way, otherwise to the nearest.
    final sizes = velocity.abs() < 300
        ? TraySize.values
        : TraySize.values
            .where((size) => velocity < 0 ? _heightOf(size, space) > height : _heightOf(size, space) < height);
    if (sizes.isEmpty) return;
    double distance(TraySize size) => (_heightOf(size, space) - height).abs();
    widget.onTrayChanged(sizes.reduce((a, b) => distance(a) <= distance(b) ? a : b));
  }

  void _onTileTap(QuickAction action) {
    if (!_editing) {
      widget.onAction(action);
    } else if (widget.catalog.pinned.contains(action)) {
      widget.catalog.unpin(action);
    } else {
      widget.catalog.pin(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      // The button to show the bar becomes its last one.
      alignment: Alignment.bottomRight,
      children: [
        _buildBar(),
        AnimatedPadding(
          duration: barAnimation,
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: widget.visible ? 0 : QuickActionBar._cornerTextHeight(context)),
          child: SizedBox(
            width: QuickActionBar._tapSize,
            // Beside the handle too, so that it's still under a thumb that just
            // showed the bar.
            height: widget.visible ? QuickActionBar.heightOf(context) : QuickActionBar._tapSize,
            child: _Toggle(visible: widget.visible, onTap: () => widget.onVisibleChanged(!widget.visible)),
          ),
        ),
      ],
    );
  }

  Widget _buildBar() {
    final compact = QuickActionBar._isCompact(context);
    return ClipRect(
      child: AnimatedAlign(
        duration: barAnimation,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topRight,
        heightFactor: widget.visible ? 1 : 0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Leaves some of the game in view above a full tray.
            final space = max(0.0, constraints.maxHeight * 0.92 - QuickActionBar.heightOf(context));
            final trayHeight = _dragHeight ?? _heightOf(widget.tray, space);
            final handle = _Handle(
              tray: widget.tray,
              onTap: () => widget.onTrayChanged(widget.tray == TraySize.closed ? TraySize.half : TraySize.closed),
              onDrag: (delta) => setState(() => _dragHeight = (trayHeight - delta).clamp(0, space)),
              onDragEnd: (details) => _onDragEnd(details, space),
            );
            return ConstrainedBox(
              // Stops it stretching across tablets and landscape phones.
              constraints: BoxConstraints(maxWidth: compact ? 720 : 560),
              child: Material(
                color: panelColor,
                elevation: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                clipBehavior: Clip.antiAlias,
                child: ListenableBuilder(
                  listenable: widget.catalog,
                  builder: (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!compact)
                        SizedBox(height: QuickActionBar._handleHeight, width: double.infinity, child: handle),
                      AnimatedContainer(
                        duration: _dragHeight == null ? barAnimation : Duration.zero,
                        curve: Curves.easeOutCubic,
                        height: trayHeight,
                        child: trayHeight == 0 ? null : _buildTray(),
                      ),
                      SizedBox(
                        height: QuickActionBar._rowHeightOf(context),
                        child: Row(
                          children: [
                            if (compact) SizedBox.square(dimension: QuickActionBar._tapSize, child: handle),
                            Expanded(
                              child: PinnedRow(
                                catalog: widget.catalog,
                                showLabels: widget.showLabels,
                                compact: compact,
                                editing: _editing,
                                onTap: _onTileTap,
                              ),
                            ),
                            const SizedBox(width: QuickActionBar._tapSize),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTray() {
    return LayoutBuilder(
      // Keeps its size while sliding, rather than squashing.
      builder: (context, constraints) => OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: 0,
        maxHeight: max(constraints.maxHeight, 160),
        child: ActionTray(
          catalog: widget.catalog,
          search: _search,
          compact: QuickActionBar._isCompact(context),
          editing: _editing,
          onEditingChanged: (editing) => setState(() => _editing = editing),
          onSearchFocused: () => widget.onTrayChanged(TraySize.full),
          onTap: _onTileTap,
        ),
      ),
    );
  }
}

/// Shows the bar when it's hidden, and hides it when it isn't.
class _Toggle extends StatelessWidget {
  const _Toggle({required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: visible ? 'Hide quick actions' : 'Quick actions',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedSwitcher(
            duration: barAnimation,
            child: visible
                ? const Icon(Icons.keyboard_double_arrow_down, color: mutedColor)
                : Container(
                    width: 44,
                    height: 44,
                    // Stands out against a dark map.
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: accentColor, width: 1.5),
                    ),
                    child: ClipOval(child: Image.asset('assets/logo.png')),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Tap it to open or close the tray, or drag it to any size.
class _Handle extends StatelessWidget {
  const _Handle({required this.tray, required this.onTap, required this.onDrag, required this.onDragEnd});

  final TraySize tray;
  final VoidCallback onTap;
  final ValueChanged<double> onDrag;
  final GestureDragEndCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final open = tray != TraySize.closed;
    return Semantics(
      button: true,
      label: open ? 'Close the tray' : 'All actions',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onVerticalDragUpdate: (details) => onDrag(details.delta.dy),
        onVerticalDragEnd: onDragEnd,
        child: Center(
          child: Icon(open ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up, color: mutedColor),
        ),
      ),
    );
  }
}
