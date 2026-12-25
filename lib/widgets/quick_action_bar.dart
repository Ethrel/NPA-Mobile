import 'dart:math';

import 'package:flutter/material.dart';

import '../action_catalog.dart';
import '../action_info.dart';
import '../quick_action.dart';
import 'action_icon.dart';

const _panelColor = Color(0xFF191C41);
const _raisedColor = Color(0xFF2D3270);
const _accentColor = Color(0xFF5C61BA);
const _mutedColor = Color(0xFFB9BCE0);
const _duration = Duration(milliseconds: 250);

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
  static const double _compactHeight = 48;
  static const double _toggleWidth = 48;

  /// Whether height is scarce, as on a phone in landscape. The bar is then one
  /// short row, with its handle and names beside the icons.
  static bool _isCompact(BuildContext context) => MediaQuery.sizeOf(context).height < 480;

  static double _rowHeightOf(BuildContext context) => _isCompact(context) ? _compactHeight : _rowHeight;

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
          duration: _duration,
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: widget.visible ? 0 : QuickActionBar._cornerTextHeight(context)),
          child: SizedBox(
            width: QuickActionBar._toggleWidth,
            // Beside the handle too, so that it's still under a thumb that just
            // showed the bar.
            height: widget.visible ? QuickActionBar.heightOf(context) : 48,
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
        duration: _duration,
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
                color: _panelColor,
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
                        duration: _dragHeight == null ? _duration : Duration.zero,
                        curve: Curves.easeOutCubic,
                        height: trayHeight,
                        child: trayHeight == 0 ? null : _buildTray(),
                      ),
                      SizedBox(
                        height: QuickActionBar._rowHeightOf(context),
                        child: Row(
                          children: [
                            if (compact) SizedBox.square(dimension: QuickActionBar._compactHeight, child: handle),
                            Expanded(
                              child: _PinnedRow(
                                catalog: widget.catalog,
                                showLabels: widget.showLabels,
                                compact: compact,
                                editing: _editing,
                                onTap: _onTileTap,
                              ),
                            ),
                            const SizedBox(width: QuickActionBar._toggleWidth),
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
        child: _Tray(
          catalog: widget.catalog,
          search: _search,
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
            duration: _duration,
            child: visible
                ? const Icon(Icons.keyboard_double_arrow_down, color: _mutedColor)
                : Container(
                    width: 44,
                    height: 44,
                    // Stands out against a dark map.
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _accentColor, width: 1.5),
                    ),
                    child: ClipOval(child: Image.asset('Logo/Logo-192x192.png')),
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
          child: Icon(open ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up, color: _mutedColor),
        ),
      ),
    );
  }
}

class _Tray extends StatelessWidget {
  const _Tray({
    required this.catalog,
    required this.search,
    required this.editing,
    required this.onEditingChanged,
    required this.onSearchFocused,
    required this.onTap,
  });

  final ActionCatalog catalog;
  final TextEditingController search;
  final bool editing;
  final ValueChanged<bool> onEditingChanged;
  final VoidCallback onSearchFocused;
  final ValueChanged<QuickAction> onTap;

  @override
  Widget build(BuildContext context) {
    // Dropping a button from the bar here removes it.
    return DragTarget<QuickAction>(
      onWillAcceptWithDetails: (details) => catalog.pinned.contains(details.data),
      onAcceptWithDetails: (details) => catalog.unpin(details.data),
      builder: (context, incoming, _) => ColoredBox(
        color: incoming.isEmpty ? Colors.transparent : Colors.white12,
        child: Column(
          children: [
            Padding(
              // Without the handle above it, it needs its own space.
              padding: EdgeInsets.fromLTRB(12, QuickActionBar._isCompact(context) ? 8 : 0, 4, 4),
              child: Row(
                children: [
                  Expanded(child: _SearchField(controller: search, onTap: onSearchFocused)),
                  TextButton(
                    onPressed: () => onEditingChanged(!editing),
                    style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(64, 48)),
                    child: Text(editing ? 'Done' : 'Edit'),
                  ),
                ],
              ),
            ),
            if (editing) _EditHint(count: catalog.pinned.length),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: search,
                builder: (context, value, _) => _buildActions(value.text.trim()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(String text) {
    final matches = [
      for (final action in catalog.available)
        if (action.matches(text)) action,
    ];
    return CustomScrollView(
      slivers: [
        if (matches.isEmpty) _message('No actions match “$text”.'),
        for (final group in ActionGroup.values)
          ..._buildGroup(group, [
            for (final action in matches)
              if (action.info.group == group) action,
          ]),
        if (!catalog.isLoaded) _message("Open a game to see everything the Agent can do."),
        const SliverPadding(padding: EdgeInsets.only(bottom: 12)),
      ],
    );
  }

  Widget _message(String text) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: _mutedColor, fontSize: 14)),
        ),
      );

  List<Widget> _buildGroup(ActionGroup group, List<QuickAction> actions) {
    if (actions.isEmpty) return const [];
    // While editing, the two halves of a pair are separate buttons to choose.
    final pairs = editing ? const <_Pair>[] : _Pair.from(actions);
    final tiles = [
      for (final action in actions)
        if (!pairs.any((pair) => pair.contains(action))) action,
    ];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Semantics(
            header: true,
            child: Text(group.title,
                style: const TextStyle(color: _mutedColor, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
      if (group == ActionGroup.time && !editing)
        SliverToBoxAdapter(child: _TimeControls(actions: actions, onTap: onTap))
      else ...[
        SliverList.list(children: [for (final pair in pairs) _PairRow(pair: pair, onTap: onTap)]),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 104, mainAxisExtent: 76),
            itemCount: tiles.length,
            itemBuilder: (context, index) => _Tile(
              action: tiles[index],
              pinned: editing ? catalog.pinned.contains(tiles[index]) : null,
              enabled: !editing || !catalog.isFull || catalog.pinned.contains(tiles[index]),
              onTap: onTap,
            ),
          ),
        ),
      ],
    ];
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onTap});

  final TextEditingController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onTap: onTap,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      textInputAction: TextInputAction.search,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      cursorColor: Colors.white,
      decoration: InputDecoration(
        hintText: 'Search actions',
        hintStyle: const TextStyle(color: _mutedColor),
        prefixIcon: const Icon(Icons.search, color: _mutedColor),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  onPressed: controller.clear,
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close, color: _mutedColor),
                ),
        ),
        filled: true,
        fillColor: _raisedColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}

class _EditHint extends StatelessWidget {
  const _EditHint({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final full = count >= ActionCatalog.maxPinned;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Text(
        full
            ? 'The bar is full. Tap a button to remove it first.'
            : 'Tap to add or remove buttons ($count of ${ActionCatalog.maxPinned}). Hold and drag the bar to reorder.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }
}

/// Two actions that turn the same thing down and up.
class _Pair {
  const _Pair(this.name, this.less, this.more);

  final String name;
  final QuickAction less;
  final QuickAction more;

  bool contains(QuickAction action) => action == less || action == more;

  /// The Agent names them "- Rulers" and "+ Rulers".
  static List<_Pair> from(List<QuickAction> actions) => [
        for (final less in actions)
          if (less.label.startsWith('- '))
            for (final more in actions)
              if (more.label == '+ ${less.label.substring(2)}') _Pair(less.label.substring(2), less, more),
      ];
}

class _PairRow extends StatelessWidget {
  const _PairRow({required this.pair, required this.onTap});

  final _Pair pair;
  final ValueChanged<QuickAction> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
      child: Row(
        children: [
          Expanded(child: Text(pair.name, style: const TextStyle(color: Colors.white, fontSize: 16))),
          for (final (action, icon, verb) in [
            (pair.less, Icons.remove, 'Decrease'),
            (pair.more, Icons.add, 'Increase'),
          ])
            _DraggableAction(
              action: action,
              child: IconButton(
                onPressed: () => onTap(action),
                icon: Icon(icon, color: Colors.white, semanticLabel: '$verb ${pair.name}'),
                style: IconButton.styleFrom(
                  backgroundColor: _raisedColor,
                  fixedSize: const Size(56, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Backwards on the left, forwards on the right, and the present in between.
class _TimeControls extends StatelessWidget {
  const _TimeControls({required this.actions, required this.onTap});

  final List<QuickAction> actions;
  final ValueChanged<QuickAction> onTap;

  /// Big steps furthest from the middle.
  static int _position(QuickAction action) {
    if (action == QuickAction.now) return 0;
    final label = action.label;
    final distance = label.contains('Micro-') ? 1 : (label.endsWith('ticks') ? 3 : 2);
    return label.contains('Back') || label.contains(': -') ? -distance : distance;
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...actions]..sort((a, b) => _position(a).compareTo(_position(b)));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final action in sorted) Expanded(child: _Tile(action: action, onTap: onTap)),
        ],
      ),
    );
  }
}

/// An icon with its name below. While editing, [pinned] shows whether it's on
/// the bar.
class _Tile extends StatelessWidget {
  const _Tile({required this.action, required this.onTap, this.pinned, this.enabled = true});

  final QuickAction action;
  final ValueChanged<QuickAction> onTap;
  final bool? pinned;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      selected: pinned,
      label: action.name,
      excludeSemantics: true,
      onTap: enabled ? () => onTap(action) : null,
      child: _DraggableAction(
        action: action,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Material(
              color: pinned == true ? _accentColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? () => onTap(action) : null,
                child: SizedBox(
                  height: 72,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _IconAndName(action: action, name: action.name)),
                      if (pinned != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Icon(
                            pinned! ? Icons.check_circle : Icons.add_circle_outline,
                            size: 18,
                            color: pinned! ? Colors.white : _mutedColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconAndName extends StatelessWidget {
  const _IconAndName({required this.action, required this.name, this.lines = 2, this.beside = false});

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

class _PinnedRow extends StatefulWidget {
  const _PinnedRow({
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
  State<_PinnedRow> createState() => _PinnedRowState();
}

class _PinnedRowState extends State<_PinnedRow> {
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
        child: Text('Open the tray and tap Edit to add buttons.', style: TextStyle(color: _mutedColor)),
      );
    }
    final buttonWidth = width / shown.length;
    return Stack(
      children: [
        if (held != null && replaced == null)
          AnimatedPositioned(
            key: const ValueKey('gap'),
            duration: _duration,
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
            duration: _duration,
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
          color: _raisedColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _mutedColor, width: 2),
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
      child: _DraggableAction(
        action: action,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
          child: Material(
            color: highlighted ? _accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _IconAndName(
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

/// Lets [child] be picked up with a long press.
class _DraggableAction extends StatelessWidget {
  const _DraggableAction({required this.action, required this.child});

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
          color: _accentColor,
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
