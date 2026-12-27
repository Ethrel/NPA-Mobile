import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';
import 'package:neptunes_pride_agent_mobile/privacy_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Preferences> load(Map<String, Object> saved) {
    SharedPreferences.setMockInitialValues(saved);
    return Preferences.load();
  }

  test('tells players who update, once', () async {
    final preferences = await load({'lastVisitedURI': 'https://np.ironhelmet.com/game/9'});
    expect(preferences.needsPolicyNotice(1), isTrue);
    expect(preferences.needsPolicyNotice(1), isTrue, reason: "they haven't closed it yet");
    preferences.policyVersion = 1;
    expect(preferences.needsPolicyNotice(1), isFalse);
    expect(preferences.needsPolicyNotice(2), isTrue);
  });

  test("doesn't tell new players until it changes again", () async {
    final preferences = await load({});
    expect(preferences.needsPolicyNotice(1), isFalse);
    preferences.lastVisitedUrl = 'https://np.ironhelmet.com/game/9';
    expect(preferences.needsPolicyNotice(1), isFalse);
    expect(preferences.needsPolicyNotice(2), isTrue);
  });

  testWidgets('the notice covers every change since the last one', (tester) async {
    Future<void> show(int since) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                TextButton(onPressed: () => showPolicyNotice(context, since: since), child: const Text('Show'))),
      ));
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
    }

    final first = find.textContaining('exactly what this app keeps');
    final messages = find.textContaining('message alerts');
    await show(0);
    expect([first.evaluate().length, messages.evaluate().length], [1, 1]);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await show(1);
    expect([first.evaluate().length, messages.evaluate().length], [0, 1]);
  });

  testWidgets('the notice links to the policy and closes', (tester) async {
    final opened = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('npa_mobile/links'),
        (call) async {
      opened.add(call.arguments);
      return null;
    });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
            builder: (context) => TextButton(onPressed: () => showPolicyNotice(context, since: 0), child: const Text('Show'))),
      ),
    ));
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read the policy'));
    await tester.pumpAndSettle();
    expect(opened, [policyUrl]);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
