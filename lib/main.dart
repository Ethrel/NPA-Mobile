import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'attack_alerts.dart';
import 'preferences.dart';
import 'privacy_policy.dart';
import 'widgets/npa_mobile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final preferences = await Preferences.load();
  // Before anything saves a page, which is how it recognizes new players.
  final policyNotice = preferences.needsPolicyNotice(policyVersion);
  // Opened by tapping an alert, so start with its game.
  if (await AttackAlerts.openedGame() case final url?) preferences.lastVisitedUrl = url;
  runApp(MaterialApp(home: NPAMobile(preferences: preferences, policyNotice: policyNotice)));
}
