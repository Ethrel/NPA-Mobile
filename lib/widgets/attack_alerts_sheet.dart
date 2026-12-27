import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../attack_alerts.dart';
import '../game_controller.dart';
import '../privacy_policy.dart';
import 'bar_style.dart';

/// Shows the alert settings over the game.
Future<void> showAttackAlerts(BuildContext context, {required AttackAlerts alerts, required GameController game}) =>
    showModalBottomSheet(
      context: context,
      backgroundColor: panelColor,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => AttackAlertsSheet(
        alerts: alerts,
        findOpenGame: game.findOpenGame,
        onOpenOptions: () {
          Navigator.pop(context);
          game.openGameOptions();
        },
      ),
    );

/// Turns alerts on and off for the open game, and chooses which ones each game has.
class AttackAlertsSheet extends StatefulWidget {
  const AttackAlertsSheet({
    super.key,
    required this.alerts,
    required this.findOpenGame,
    required this.onOpenOptions,
  });

  final AttackAlerts alerts;
  final Future<OpenGame?> Function() findOpenGame;

  /// Opens the game's options, to make an API key.
  final VoidCallback onOpenOptions;

  @override
  State<AttackAlertsSheet> createState() => _AttackAlertsSheetState();
}

class _AttackAlertsSheetState extends State<AttackAlertsSheet> {
  OpenGame? _open;
  List<WatchedGame> _watched = const [];
  bool _loading = true;
  bool _busy = false;
  String? _problem;

  /// Whether [_problem] is solved in Android's settings.
  bool _blocked = false;

  /// Whether Android lets the app keep running in the background.
  bool _unrestricted = true;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The player may be back from changing the battery setting.
    _lifecycle = AppLifecycleListener(onResume: _checkBattery);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkBattery() async {
    final unrestricted = await widget.alerts.isUnrestricted();
    if (mounted) setState(() => _unrestricted = unrestricted);
  }

  Future<void> _load() async {
    final (open, watched, _) = await (widget.findOpenGame(), widget.alerts.games(), _checkBattery()).wait;
    if (!mounted) return;
    setState(() {
      _open = open;
      _watched = watched;
      _loading = false;
    });
  }

  Future<void> _turn(String id, bool on) => _change(() async {
        if (!on) {
          await widget.alerts.turnOff(id);
          return true;
        }
        if (!await widget.alerts.requestPermission()) return false;
        await widget.alerts.turnOn(_open!);
        return true;
      });

  /// Asks before alerts may use the player's sign-in, each time it's turned on.
  Future<bool> _allowSignIn() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Let message alerts use your sign-in?'),
          content: const SingleChildScrollView(
            child: Text("An API key can't see messages. To check for new ones while it's closed, the app has to use your "
                "Neptune's Pride sign-in. That's the login cookie its browser already keeps so that you stay signed in. The "
                'app sends it in its own request, separately from the game page.\n\n'
                "A sign-in can do anything you can do in the game. Message alerts only use it to ask for your newest "
                "messages, and send it only to Neptune's Pride. They don't copy it, mark messages as read or save what "
                'they say. Notifications show who wrote and the subject.\n\n'
                'You can turn this off at any time. The other alerts never use your sign-in.'),
          ),
          actions: [
            TextButton(onPressed: () => openPrivacyPolicy(context), child: const Text('Privacy policy')),
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Allow')),
          ],
        ),
      ) ??
      false;

  Future<void> _choose(WatchedGame game, Alert alert, bool on) async {
    if (alert == Alert.messages && on && !await _allowSignIn()) return;
    if (!mounted) return;
    final alerts = {...game.alerts};
    on ? alerts.add(alert) : alerts.remove(alert);
    // With nothing left to tell, there's nothing to check either.
    if (alerts.isEmpty) return _turn(game.id, false);
    return _change(() async {
      if (on && !await widget.alerts.requestPermission()) return false;
      await widget.alerts.choose(game.id, alerts);
      return true;
    });
  }

  /// Makes a [change], which returns false if notifications aren't allowed, and
  /// shows how it went.
  Future<void> _change(Future<bool> Function() change) async {
    setState(() {
      _busy = true;
      _problem = null;
      _blocked = false;
    });
    String? problem;
    var blocked = false;
    try {
      if (!await change()) {
        problem = 'Notifications are turned off for this app.';
        blocked = true;
      }
    } on PlatformException catch (error) {
      problem = switch (error.code) {
        'key' => "Your API key no longer works. Make a new one in the game's options, then try again.",
        'signedOut' => "You're signed out of Neptune's Pride. Sign in, then try again.",
        _ => "Couldn't reach the game. Check your connection and try again.",
      };
    }
    final watched = await widget.alerts.games();
    if (!mounted) return;
    setState(() {
      _watched = watched;
      _problem = problem;
      _blocked = blocked;
      _busy = false;
    });
  }

  String _status(WatchedGame game) {
    if (game.stopped) return 'Stopped: the API key no longer works';
    final time = game.lastCheck;
    if (time == null) return 'Not checked yet';
    final clock = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return DateUtils.isSameDay(time, DateTime.now())
        ? 'Last checked at $clock'
        : 'Last checked ${MaterialLocalizations.of(context).formatShortMonthDay(time)} at $clock';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text('Alerts', size: 20, color: Colors.white, header: true),
            _text('Get a notification when something happens in your game, even while the app is closed.'),
            _text("While alerts are on, the app saves the game's API key on this phone and uses it to check the game in the "
                "background. Alerts send it only to Neptune's Pride. While alerts are off, they save nothing."),
            _text("Separately, the Agent sends API keys to its own server, whether or not you use alerts."),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => openPrivacyPolicy(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(64, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Privacy policy'),
              ),
            ),
            if (_loading)
              const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: Colors.white)))
            else ...[
              ..._buildOpenGame(),
              for (final game in _watched)
                if (game.id != _open?.id) ...[
                  _buildSwitch(game.id, game.name, game),
                  ..._buildChoices(game),
                ],
              if (_problem case final problem?) _text(problem, color: Colors.white),
              if (_blocked) _button('Open notification settings', widget.alerts.openSettings),
              if (_watched.any((game) => !game.stopped))
                if (_unrestricted)
                  _text('The app checks just after each tick. Android can still delay a check by several minutes.')
                else ...[
                  _text('One more step', size: 16, color: Colors.white, header: true),
                  _text("Your phone may stop the checks when you're not using the app, so you could miss an alert. To "
                      "prevent that, set this app's battery use to Unrestricted. You may need to tap Battery or "
                      'Allow background usage to find it.', color: Colors.white),
                  _button('Open battery settings', widget.alerts.openBatterySettings),
                ],
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildOpenGame() {
    final open = _open;
    if (open == null) return [_text('Open a game to turn on its alerts.', color: Colors.white)];
    final watched = _watched.where((game) => game.id == open.id).firstOrNull;
    if (watched == null && !open.hasApi) {
      return [_text("${open.name} doesn't allow API keys, which alerts need.", color: Colors.white)];
    }
    if (watched == null && open.key == null) {
      return [
        _text("Alerts for ${open.name} need an API key, which lets the app see the game as you do. In the game's options, "
            'find API and tap Generate. Then come back here.', color: Colors.white),
        _button("Open the game's options", widget.onOpenOptions),
      ];
    }
    return [
      _buildSwitch(open.id, open.name, watched),
      if (watched != null) ..._buildChoices(watched),
      if (watched != null && watched.stopped) ...[
        _text("To start again, make a new key: in the game's options, find API and tap Generate.", color: Colors.white),
        _button("Open the game's options", widget.onOpenOptions),
      ],
    ];
  }

  Widget _buildSwitch(String id, String name, WatchedGame? watched) => SwitchListTile(
        value: watched != null,
        onChanged: _busy ? null : (on) => _turn(id, on),
        activeTrackColor: accentColor,
        title: Text(name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(watched == null ? 'Off' : _status(watched), style: const TextStyle(color: mutedColor)),
      );

  /// Which alerts [game] has.
  List<Widget> _buildChoices(WatchedGame game) => [
        if (!game.stopped)
          for (final alert in Alert.values)
            CheckboxListTile(
              value: game.alerts.contains(alert),
              onChanged: _busy ? null : (on) => _choose(game, alert, on!),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.only(left: 16, right: 16),
              dense: true,
              activeColor: accentColor,
              checkColor: Colors.white,
              side: const BorderSide(color: mutedColor, width: 2),
              title: Text(alert.title, style: const TextStyle(color: Colors.white, fontSize: 14)),
              subtitle: Text(alert.description, style: const TextStyle(color: mutedColor, fontSize: 13)),
            ),
      ];

  Widget _text(String text, {double size = 14, Color color = mutedColor, bool header = false}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Semantics(header: header, child: Text(text, style: TextStyle(color: color, fontSize: size))),
      );

  Widget _button(String label, VoidCallback onPressed) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(backgroundColor: accentColor, foregroundColor: Colors.white),
          child: Text(label),
        ),
      );
}
