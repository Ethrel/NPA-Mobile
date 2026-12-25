import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/quick_action.dart';
import 'package:neptunes_pride_agent_mobile/widgets/quick_action_bar.dart';

void main() {
  Future<List<QuickAction>> pump(WidgetTester tester, {required bool visible, Size size = const Size(390, 844)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final tapped = <QuickAction>[];
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.bottomCenter,
        child: QuickActionBar(visible: visible, showLabels: true, onAction: tapped.add),
      ),
    ));
    await tester.pumpAndSettle();
    return tapped;
  }

  for (final size in const [Size(320, 568), Size(390, 844), Size(844, 390)]) {
    testWidgets('fits every button at $size', (tester) async {
      final tapped = await pump(tester, visible: true, size: size);
      for (final action in QuickAction.values) {
        await tester.tap(find.byIcon(action.icon));
      }
      expect(tapped, QuickAction.values);
      expect(tester.getSize(find.byType(QuickActionBar)).height, lessThanOrEqualTo(96));
    });
  }

  testWidgets('takes no space and no taps when hidden', (tester) async {
    await pump(tester, visible: false);
    expect(tester.getSize(find.byType(QuickActionBar)).height, 0);
    expect(find.byIcon(Icons.refresh).hitTestable(), findsNothing);
  });

  testWidgets('animates open and closed', (tester) async {
    await pump(tester, visible: false);
    await pump(tester, visible: true);
    expect(find.byIcon(Icons.refresh).hitTestable(), findsOneWidget);
  });
}
