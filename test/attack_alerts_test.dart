import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/attack_alerts.dart';
import 'package:neptunes_pride_agent_mobile/widgets/attack_alerts_sheet.dart';

const game = OpenGame(id: '9', url: 'https://np.ironhelmet.com/game/9', name: 'Mu Test', key: 'abc');

void main() {
  const channel = MethodChannel('npa_mobile/alerts');
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  late List<Map<String, Object?>> watched;
  late List<MethodCall> calls;
  late bool allowed;
  late bool unrestricted;
  String? failure;
  var optionsOpened = 0;

  setUp(() {
    watched = [];
    calls = [];
    allowed = true;
    unrestricted = true;
    failure = null;
    optionsOpened = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'games':
          return watched;
        case 'isUnrestricted':
          return unrestricted;
        case 'requestPermission':
          return allowed;
        case 'turnOn':
          if (failure case final code?) throw PlatformException(code: code);
          watched = [
            {'id': '9', 'url': game.url, 'name': 'Mu Test', 'lastCheck': DateTime.now().millisecondsSinceEpoch, 'stopped': false, 'alerts': ['attacks']},
          ];
        case 'choose':
          if (failure case final code?) throw PlatformException(code: code);
          watched = [{...watched.single, 'alerts': (call.arguments as Map)['alerts'] as List}];
        case 'turnOff':
          watched = [];
      }
      return null;
    });
  });

  Future<void> show(WidgetTester tester, OpenGame? open) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AttackAlertsSheet(
          alerts: AttackAlerts(onOpen: (_) {}),
          findOpenGame: () async => open,
          onOpenOptions: () => optionsOpened++,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('turns alerts on and off', (tester) async {
    await show(tester, game);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    final turnOn = calls.singleWhere((call) => call.method == 'turnOn');
    expect(turnOn.arguments, {'id': '9', 'url': game.url, 'key': 'abc'});
    expect(find.textContaining('Last checked at'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('chooses what to be told about', (tester) async {
    await show(tester, game);
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    Future<void> tap(String title) async {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    bool isOn(String title) => tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, title)).value!;
    expect([isOn('Attacks'), isOn('Production soon')], [true, false]);
    await tap('Production soon');
    expect(calls.lastWhere((call) => call.method == 'choose').arguments, {'id': '9', 'alerts': ['attacks', 'productionSoon']});
    expect(isOn('Production soon'), isTrue);

    failure = 'failed';
    await tap('Research');
    expect(isOn('Research'), isFalse);
    expect(find.textContaining("Couldn't reach the game"), findsOneWidget);
    failure = null;

    // Without any left, the game's alerts turn off.
    await tap('Attacks');
    await tap('Production soon');
    expect(calls.map((call) => call.method), contains('turnOff'));
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('asks before using the sign-in for messages', (tester) async {
    await show(tester, game);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    Future<void> answer(String button) async {
      await tester.ensureVisible(find.text('Messages'));
      await tester.tap(find.text('Messages'));
      await tester.pumpAndSettle();
      expect(find.text('Let message alerts use your sign-in?'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }

    await answer('Not now');
    expect(calls.map((call) => call.method), isNot(contains('choose')));

    failure = 'signedOut';
    await answer('Allow');
    expect(find.textContaining("You're signed out"), findsOneWidget);

    failure = null;
    await answer('Allow');
    expect(calls.lastWhere((call) => call.method == 'choose').arguments, {'id': '9', 'alerts': ['attacks', 'messages']});

    // Turning it off needs no question.
    await tester.ensureVisible(find.text('Messages'));
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(calls.lastWhere((call) => call.method == 'choose').arguments, {'id': '9', 'alerts': ['attacks']});
  });

  testWidgets("doesn't turn on without permission", (tester) async {
    allowed = false;
    await show(tester, game);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), isNot(contains('turnOn')));
    await tester.tap(find.text('Open notification settings'));
    expect(calls.last.method, 'openSettings');
  });

  testWidgets('asks for unrestricted battery use until it is set', (tester) async {
    unrestricted = false;
    await show(tester, game);
    expect(find.text('Open battery settings'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open battery settings'));
    await tester.tap(find.text('Open battery settings'));
    expect(calls.last.method, 'openBatterySettings');

    // Goes to Android's settings and back.
    unrestricted = true;
    for (final state in [
      AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, //
      AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Open battery settings'), findsNothing);
    expect(find.textContaining('checks just after each tick'), findsOneWidget);
  });

  testWidgets('explains why it could not turn on', (tester) async {
    failure = 'key';
    await show(tester, game);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.textContaining('key no longer works'), findsOneWidget);
    failure = 'failed';
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't reach the game"), findsOneWidget);
  });

  testWidgets('helps make an API key', (tester) async {
    await show(tester, const OpenGame(id: '9', url: '', name: 'Mu Test'));
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.text("Open the game's options"));
    expect(optionsOpened, 1);
  });

  testWidgets('says when a key has stopped working', (tester) async {
    watched = [
      {'id': '9', 'url': game.url, 'name': 'Mu Test', 'lastCheck': null, 'stopped': true, 'alerts': ['attacks']},
    ];
    await show(tester, const OpenGame(id: '9', url: '', name: 'Mu Test'));
    expect(find.textContaining('Stopped'), findsOneWidget);
    expect(find.text("Open the game's options"), findsOneWidget);
  });

  testWidgets('lists other games outside a game', (tester) async {
    watched = [
      {'id': '7', 'url': 'https://np.ironhelmet.com/game/7', 'name': 'Other', 'lastCheck': null, 'stopped': false, 'alerts': ['attacks']},
    ];
    await show(tester, null);
    expect(find.text('Open a game to turn on its alerts.'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
  });

  test('reads what the page reports', () {
    final open = OpenGame.fromJson('{"id":"9","url":"u","name":"Mu","key":null,"hasApi":true}')!;
    expect((open.id, open.name, open.key), ('9', 'Mu', null));
    expect(OpenGame.fromJson('null'), isNull);
  });

  test('only needs the key of a game with alerts on', () async {
    final alerts = AttackAlerts(onOpen: (_) {});
    expect(await alerts.areOnFor(game.url), isFalse);
    watched = [
      {'id': '9', 'url': game.url, 'name': 'Mu Test', 'lastCheck': null, 'stopped': false, 'alerts': ['attacks']},
    ];
    expect(await alerts.areOnFor('${game.url}#inbox'), isTrue);
    expect(await alerts.areOnFor('https://np.ironhelmet.com/game/7'), isFalse);
  });

  test('passes on a new key', () async {
    AttackAlerts(onOpen: (_) {}).keepKey(game);
    await Future<void>.delayed(Duration.zero);
    expect(calls.single.arguments, {'id': '9', 'key': 'abc'});
  });
}
