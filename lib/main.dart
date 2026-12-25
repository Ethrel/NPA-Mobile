import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'preferences.dart';
import 'widgets/npa_mobile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final preferences = await Preferences.load();
  runApp(MaterialApp(home: NPAMobile(preferences: preferences)));
}
