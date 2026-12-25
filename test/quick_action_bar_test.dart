import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/action_catalog.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';
import 'package:neptunes_pride_agent_mobile/quick_action.dart';
import 'package:neptunes_pride_agent_mobile/widgets/quick_action_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stars = QuickAction('Stars', '*');
const trading = QuickAction('Trading', 'e');
const fewerRulers = QuickAction('- Rulers', '8');
const moreRulers = QuickAction('+ Rulers', '9');
const back = QuickAction('Time Machine: Back', 'ctrl+,');
const forward = QuickAction('Time Machine: Forward', 'ctrl+.');

void main() {
  late ActionCatalog catalog;
  late List<QuickAction> tapped;
  late TraySize tray;
  late bool shown;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    catalog = ActionCatalog(await Preferences.load());
    catalog.updateHotkeys(jsonEncode([
      ...QuickAction.defaults.where((a) => a.hotkey != null),
      ...[stars, trading, fewerRulers, moreRulers, back, forward],
    ]));
    tapped = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    bool visible = true,
    TraySize open = TraySize.closed,
    Size size = const Size(390, 844),
  }) async {
    tray = open;
    shown = visible;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.bottomCenter,
            child: QuickActionBar(
              catalog: catalog,
              visible: shown,
              onVisibleChanged: (visible) => setState(() => shown = visible),
              tray: tray,
              showLabels: true,
              onTrayChanged: (size) => setState(() => tray = size),
              onAction: tapped.add,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  // The bar is below the tray, so its copy of an action comes last.
  Finder onBar(String name) => find.text(name).last;

  Future<void> drag(WidgetTester tester, Finder from, Offset to) async {
    final gesture = await tester.startGesture(tester.getCenter(from));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  List<String> pinned() => [for (final action in catalog.pinned) action.name];

  for (final size in const [Size(320, 568), Size(390, 844), Size(844, 390)]) {
    for (final open in TraySize.values) {
      testWidgets('fits a full bar and a ${open.name} tray at $size', (tester) async {
        catalog
          ..pin(stars)
          ..pin(trading);
        await pump(tester, size: size, open: open);
        for (final action in catalog.pinned) {
          await tester.tap(onBar(action.name));
        }
        expect(tapped, catalog.pinned);
        expect(tester.getSize(find.byType(QuickActionBar)).height, lessThan(size.height));
      });
    }
  }

  // In landscape the bar is too short to reach the same spot.
  for (final (size, textHeight) in const [(Size(360, 780), 33), (Size(844, 390), 44), (Size(1280, 800), 44)]) {
    testWidgets('shows and hides from the corner, above its text, at $size', (tester) async {
      await pump(tester, visible: false, size: size);
      expect(find.byIcon(Icons.refresh).hitTestable(), findsNothing);
      final spot = tester.getCenter(find.bySemanticsLabel('Quick actions'));
      final rocket = tester.getRect(find.byType(ClipOval));
      expect(size.width - rocket.right, lessThan(8));
      expect(size.height - rocket.bottom, inInclusiveRange(textHeight, textHeight + 4));
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.refresh).hitTestable(), findsOneWidget);
      await (size.height < 480 ? tester.tap(find.bySemanticsLabel('Hide quick actions')) : tester.tapAt(spot));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.refresh).hitTestable(), findsNothing);
      expect(tapped, isEmpty);
    });
  }

  testWidgets('leaves the rest of the map tappable when hidden', (tester) async {
    await pump(tester, visible: false);
    final bar = tester.renderObject<RenderBox>(find.byType(QuickActionBar));
    expect(bar.hitTest(BoxHitTestResult(), position: Offset(20, bar.size.height - 20)), isFalse);
  });

  testWidgets('opens by tapping, and changes size by swiping', (tester) async {
    await pump(tester);
    expect(find.text('Stars'), findsNothing);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();
    expect(tray, TraySize.half);
    await tester.fling(find.byIcon(Icons.keyboard_arrow_down), const Offset(0, -100), 800);
    await tester.pumpAndSettle();
    expect(tray, TraySize.full);
    await tester.tap(find.text('Stars'));
    expect(tapped, [stars]);
    await tester.fling(find.byIcon(Icons.keyboard_arrow_down), const Offset(0, 100), 800);
    await tester.pumpAndSettle();
    expect(tray, TraySize.half);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();
    expect(find.text('Stars'), findsNothing);
  });

  testWidgets('groups actions, with pairs and time travel in rows', (tester) async {
    await pump(tester, open: TraySize.full);
    for (final group in ['Time Machine', 'Map', 'Reports', 'Agent']) {
      expect(find.text(group), findsOneWidget);
    }
    expect(find.text('Routes'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Decrease Rulers'));
    await tester.tap(find.bySemanticsLabel('Increase Rulers'));
    await tester.tap(find.text('Now'));
    expect(tapped, [fewerRulers, moreRulers, QuickAction.now]);
    final x = [
      for (final name in ['Back', 'Now', 'Forward']) tester.getCenter(find.text(name)).dx
    ];
    expect(x, [...x]..sort());
  });

  testWidgets('searches names and groups', (tester) async {
    await pump(tester, open: TraySize.half);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tray, TraySize.full);
    await tester.enterText(find.byType(TextField), 'report tra');
    await tester.pump();
    expect(find.text('Trading'), findsOneWidget);
    expect(find.text('Stars'), findsNothing);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('No actions match “xyz”.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pump();
    expect(find.text('Stars'), findsOneWidget);
  });

  testWidgets('adds and removes buttons by tapping in edit mode', (tester) async {
    await pump(tester, open: TraySize.full);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stars'));
    await tester.pumpAndSettle();
    await tester.tap(onBar('Refresh'));
    await tester.pumpAndSettle();
    expect(pinned(), ['Options', 'Colours', 'Timebase', 'Stars']);
    expect(tapped, isEmpty);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(onBar('Stars'));
    expect(tapped, [stars]);
  });

  testWidgets('a full bar takes no more buttons', (tester) async {
    catalog
      ..pin(stars)
      ..pin(trading);
    await pump(tester, open: TraySize.full);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The bar is full'), findsOneWidget);
    await tester.tap(find.text('Forward'));
    expect(pinned(), isNot(contains('Forward')));
  });

  testWidgets('drags an action from the tray onto the bar', (tester) async {
    await pump(tester, open: TraySize.full);
    await drag(tester, find.text('Stars'), tester.getCenter(onBar('Refresh')));
    expect(pinned(), ['Options', 'Stars', 'Refresh', 'Colours', 'Timebase']);
    expect(tapped, isEmpty);
  });

  testWidgets('opens a gap where a dragged action will land', (tester) async {
    await pump(tester, open: TraySize.full);
    final gesture = await tester.startGesture(tester.getCenter(find.text('Stars')));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveTo(tester.getCenter(onBar('Refresh')));
    await tester.pumpAndSettle();
    final gap = tester.getRect(find.byKey(const ValueKey('gap')));
    expect(tester.getRect(onBar('Options')).right, lessThanOrEqualTo(gap.left));
    expect(tester.getRect(onBar('Refresh')).left, greaterThanOrEqualTo(gap.right));
    // Past the last button, it lands at the end.
    await gesture.moveTo(Offset(335, gap.center.dy));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey('gap'))).right, 390 - 48);
    // Away from the bar, the gap closes and nothing changes.
    await gesture.moveTo(const Offset(195, 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gap')), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pinned(), ['Options', 'Refresh', 'Colours', 'Timebase']);
  });

  testWidgets('on a full bar, a dragged action replaces the one under it', (tester) async {
    catalog
      ..pin(stars)
      ..pin(trading);
    await pump(tester, open: TraySize.full);
    await drag(tester, find.text('Forward'), tester.getCenter(onBar('Refresh')));
    expect(pinned(), ['Options', 'Forward', 'Colours', 'Timebase', 'Stars', 'Trading']);
  });

  testWidgets('Now stays Now on the bar, apart from Refresh', (tester) async {
    await pump(tester, open: TraySize.full);
    await drag(tester, find.text('Now'), tester.getCenter(onBar('Refresh')));
    expect(pinned(), ['Options', 'Now', 'Refresh', 'Colours', 'Timebase']);
    expect(ActionCatalog(await Preferences.load()).pinned, catalog.pinned);
  });

  testWidgets('is shorter in landscape', (tester) async {
    await pump(tester);
    expect(tester.getSize(find.byType(QuickActionBar)).height, 92);
    await pump(tester, size: const Size(780, 360));
    expect(tester.getSize(find.byType(QuickActionBar)).height, 48);
    // The names are beside the icons.
    final icon = tester.getRect(find.byIcon(Icons.refresh)), name = tester.getRect(onBar('Refresh'));
    expect(name.left, greaterThan(icon.right));
    expect(name.center.dy, moreOrLessEquals(icon.center.dy, epsilon: 1));
  });

  testWidgets('drags an action off the bar into the tray', (tester) async {
    await pump(tester, open: TraySize.full);
    await drag(tester, onBar('Colours'), tester.getCenter(find.text('Stars')));
    expect(pinned(), ['Options', 'Refresh', 'Timebase']);
  });

  testWidgets('drags to reorder the bar', (tester) async {
    await pump(tester);
    await drag(tester, onBar('Timebase'), tester.getCenter(onBar('Options')));
    expect(pinned(), ['Timebase', 'Options', 'Refresh', 'Colours']);
  });

  testWidgets('an emptied bar can be refilled', (tester) async {
    for (final action in catalog.pinned) {
      catalog.unpin(action);
    }
    await pump(tester, open: TraySize.full);
    await drag(tester, find.text('Stars'), const Offset(195, 830));
    expect(pinned(), ['Stars']);
  });
}
