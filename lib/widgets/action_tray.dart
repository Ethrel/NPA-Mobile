import 'package:flutter/material.dart';

import '../action_catalog.dart';
import '../action_info.dart';
import '../privacy_policy.dart';
import '../quick_action.dart';
import 'action_icon.dart';
import 'bar_style.dart';
import 'draggable_action.dart';

/// Every action, grouped and searchable, to use or to put on the bar.
class ActionTray extends StatelessWidget {
  const ActionTray({
    super.key,
    required this.catalog,
    required this.search,
    required this.compact,
    required this.editing,
    required this.onEditingChanged,
    required this.onSearchFocused,
    required this.onTap,
  });

  final ActionCatalog catalog;
  final TextEditingController search;
  final bool compact;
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
              padding: EdgeInsets.fromLTRB(12, compact ? 8 : 0, 4, 4),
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
        if (text.isEmpty && !editing)
          SliverToBoxAdapter(
            child: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openPrivacyPolicy(context),
                  style: TextButton.styleFrom(foregroundColor: mutedColor, minimumSize: const Size(64, 48)),
                  child: const Text('Privacy policy'),
                ),
              ),
            ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 12)),
      ],
    );
  }

  Widget _message(String text) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: mutedColor, fontSize: 14)),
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
                style: const TextStyle(color: mutedColor, fontSize: 14, fontWeight: FontWeight.w600)),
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
        hintStyle: const TextStyle(color: mutedColor),
        prefixIcon: const Icon(Icons.search, color: mutedColor),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  onPressed: controller.clear,
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close, color: mutedColor),
                ),
        ),
        filled: true,
        fillColor: raisedColor,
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
            DraggableAction(
              action: action,
              child: IconButton(
                onPressed: () => onTap(action),
                icon: Icon(icon, color: Colors.white, semanticLabel: '$verb ${pair.name}'),
                style: IconButton.styleFrom(
                  backgroundColor: raisedColor,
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
      child: DraggableAction(
        action: action,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Material(
              color: pinned == true ? accentColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? () => onTap(action) : null,
                child: SizedBox(
                  height: 72,
                  child: Stack(
                    children: [
                      Positioned.fill(child: IconAndName(action: action, name: action.name)),
                      if (pinned != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Icon(
                            pinned! ? Icons.check_circle : Icons.add_circle_outline,
                            size: 18,
                            color: pinned! ? Colors.white : mutedColor,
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
