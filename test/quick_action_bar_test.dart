import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/action_catalog.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';
import 'package:neptunes_pride_agent_mobile/quick_action.dart';
import 'package:neptunes_pride_agent_mobile/widgets/quick_action_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stars = QuickAction('Stars', '*');
const trading = QuickAction('Trading', 'e');

void main() {
  late ActionCatalog catalog;
  late List<QuickAction> tapped;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    catalog = ActionCatalog(await Preferences.load());
    catalog.updateHotkeys(jsonEncode([...QuickAction.defaults.where((a) => a.hotkey != null), stars, trading]));
    tapped = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    bool visible = true,
    bool trayOpen = false,
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => Align(
          alignment: Alignment.bottomCenter,
          child: QuickActionBar(
            catalog: catalog,
            visible: visible,
            trayOpen: trayOpen,
            showLabels: true,
            onTrayToggled: (open) => setState(() => trayOpen = open),
            onAction: tapped.add,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> drag(WidgetTester tester, String from, Offset to) async {
    final gesture = await tester.startGesture(tester.getCenter(find.text(from)));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  List<String> pinned() => [for (final action in catalog.pinned) action.label];

  for (final size in const [Size(320, 568), Size(390, 844), Size(844, 390)]) {
    testWidgets('fits a full bar and the tray at $size', (tester) async {
      catalog
        ..pin(stars)
        ..pin(trading);
      await pump(tester, size: size, trayOpen: true);
      for (final action in catalog.pinned) {
        await tester.tap(find.text(action.label));
      }
      expect(tapped, catalog.pinned);
      expect(
        tester.getSize(find.byType(QuickActionBar)).height,
        moreOrLessEquals(QuickActionBar.heightFor(size, ActionCatalog.maxPinned, trayOpen: true)),
      );
    });
  }

  testWidgets('takes no space and no taps when hidden', (tester) async {
    await pump(tester, visible: false);
    expect(tester.getSize(find.byType(QuickActionBar)).height, 0);
    expect(find.byIcon(Icons.refresh).hitTestable(), findsNothing);
  });

  testWidgets('opens and closes the tray by tapping or swiping', (tester) async {
    await pump(tester);
    expect(find.text('Stars'), findsNothing);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stars'));
    expect(tapped, [stars]);
    await tester.fling(find.byIcon(Icons.keyboard_arrow_down), const Offset(0, 100), 800);
    await tester.pumpAndSettle();
    expect(find.text('Stars'), findsNothing);
  });

  testWidgets('drags an action from the tray onto the bar', (tester) async {
    await pump(tester, trayOpen: true);
    await drag(tester, 'Stars', tester.getCenter(find.text('Refresh')));
    expect(pinned(), ['Open Options', 'Stars', 'Refresh', 'Colours', 'Timebase']);
    expect(tapped, isEmpty);
  });

  testWidgets('drags an action off the bar into the tray', (tester) async {
    await pump(tester, trayOpen: true);
    await drag(tester, 'Colours', tester.getCenter(find.text('Stars')));
    expect(pinned(), ['Open Options', 'Refresh', 'Timebase']);
  });

  testWidgets('drags to reorder the bar', (tester) async {
    await pump(tester);
    await drag(tester, 'Timebase', tester.getCenter(find.text('Open Options')));
    expect(pinned(), ['Timebase', 'Open Options', 'Refresh', 'Colours']);
  });

  testWidgets('an emptied bar can be refilled', (tester) async {
    for (final action in catalog.pinned) {
      catalog.unpin(action);
    }
    await pump(tester, trayOpen: true);
    await drag(tester, 'Stars', const Offset(195, 830));
    expect(pinned(), ['Stars']);
  });
}
