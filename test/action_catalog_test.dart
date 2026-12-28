import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/action_catalog.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';
import 'package:neptunes_pride_agent_mobile/quick_action.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stars = QuickAction('Stars', '*');
const trading = QuickAction('Trading', 'e');
const accounting = QuickAction('Accounting', 'a');

void main() {
  late Preferences preferences;

  Future<ActionCatalog> catalog([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    preferences = await Preferences.load();
    return ActionCatalog(preferences);
  }

  List<String> labels(Iterable<QuickAction> actions) => [for (final action in actions) action.label];

  test('starts with the defaults', () async {
    expect((await catalog()).pinned, QuickAction.defaults);
  });

  test('offers what the game reports, sorted into groups', () async {
    final actions = await catalog();
    expect(actions.isLoaded, isFalse);
    actions.updateHotkeys(jsonEncode(const [
      QuickAction('Brand new', 'z'),
      trading,
      QuickAction('Controls', '~'),
      stars,
      QuickAction('Time Machine: Back', 'ctrl+,'),
    ]));
    expect(actions.isLoaded, isTrue);
    expect(labels(actions.available), ['Time Machine: Back', 'Time Machine: Now', 'Stars', 'Trading', 'Refresh', 'Attack Alerts', 'Brand new']);
  });

  test('saves changes for the next launch', () async {
    final actions = await catalog();
    actions.pin(stars, 0);
    actions.unpin(QuickAction.refresh);
    expect(labels(ActionCatalog(preferences).pinned), ['Stars', 'Open Options', 'Colours', 'Timebase']);
  });

  test('moves an action that is already on the bar', () async {
    final actions = await catalog();
    actions.pin(QuickAction.refresh, 3);
    expect(labels(actions.pinned), ['Open Options', 'Colours', 'Timebase', 'Refresh']);
    actions.pin(QuickAction.refresh, 0);
    expect(labels(actions.pinned), ['Refresh', 'Open Options', 'Colours', 'Timebase']);
  });

  test('replaces instead of growing when full', () async {
    final actions = await catalog();
    actions
      ..pin(stars)
      ..pin(trading);
    expect(actions.isFull, isTrue);
    actions.pin(accounting);
    expect(actions.pinned, isNot(contains(accounting)));
    actions.pin(accounting, 1);
    expect(actions.pinned.length, ActionCatalog.maxPinned);
    expect(actions.pinned[1], accounting);
  });

  test('follows a changed hotkey or label', () async {
    final actions = await catalog();
    actions
      ..unpin(QuickAction.refresh)
      ..pin(const QuickAction('Time Machine: -24 ticks', 'ctrl+m'));
    actions.updateHotkeys(jsonEncode(const [QuickAction('Colours', 'ctrl+q'), QuickAction('Time Machine: -20 ticks', 'ctrl+m')]));
    expect(actions.pinned, contains(const QuickAction('Colours', 'ctrl+q')));
    expect(labels(actions.pinned), contains('Time Machine: -20 ticks'));
    expect(actions.pinned.length, 4);
  });

  test('survives bad data', () async {
    expect((await catalog({'pinnedActions': '{oops'})).pinned, QuickAction.defaults);
    final actions = await catalog();
    actions
      ..updateHotkeys('not json')
      ..updateHotkeys('[{"label": 3}, null, {"label": "No key", "hotkey": null}]');
    expect(actions.pinned, QuickAction.defaults);
  });
}
