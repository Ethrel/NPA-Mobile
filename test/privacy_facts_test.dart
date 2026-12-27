import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';

/// What the app saves and sends, as the privacy policy describes it. If a test
/// here fails, check the policy in site/ first, then update the list.
const permissions = {'INTERNET', 'POST_NOTIFICATIONS', 'ACCESS_NETWORK_STATE', 'RECEIVE_BOOT_COMPLETED'};
const packages = {
  'flutter', 'flutter_svg', 'http', 'shared_preferences', //
  'webview_flutter', 'webview_flutter_android', 'webview_flutter_wkwebview',
};
const androidPackages = {'androidx.core:core'};
const hosts = {'np.ironhelmet.com', 'bitbucket.org', 'ethrel.github.io'};
const settings = {'lastVisitedURI', 'npaInjectURI', 'labelsVisible', 'pinnedActions', 'policyVersion'};
const alertFields = {
  'url', 'key', 'name', 'known', 'nextCheck', 'lastCheck', 'alerts', 'production', 'warnedFor', 'levels', //
  'messagesSeen',
};

const reason = 'Check the privacy policy (site/Privacy Policy.md), then update this list.';
const kotlin = 'android/app/src/main/kotlin/net/ethrel/npa_mobile';

String read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

Set<String> find(String pattern, String text) =>
    {for (final match in RegExp(pattern, multiLine: true).allMatches(text)) match[1]!};

/// All of the app's own code.
String code() => [
      for (final folder in ['lib', 'assets/scripts', kotlin])
        for (final file in Directory(folder).listSync(recursive: true).whereType<File>()) read(file.path),
    ].join('\n');

void main() {
  final policy = read('site/Privacy Policy.md');
  final manifest = read('android/app/src/main/AndroidManifest.xml');

  test('permissions', () {
    expect(find(r'<uses-permission[^>]*android:name="android\.permission\.(\w+)"', manifest), permissions,
        reason: reason);
    expect('<uses-permission'.allMatches(manifest), hasLength(permissions.length), reason: reason);
  });

  test('packages', () {
    final section = read('pubspec.yaml')
        .split(RegExp(r'^dependencies:\n', multiLine: true))[1]
        .split(RegExp(r'^\w', multiLine: true))
        .first;
    expect(find(r'^  (\w+):', section), packages, reason: reason);
    expect(find(r'^\s*implementation\("([^"]+):[^:"]+"\)', read('android/app/build.gradle.kts')), androidPackages,
        reason: reason);
  });

  test('addresses', () {
    final links = find(r"(?:https?|wss?)://([\w-]+(?:\.[\w-]+)+)", code());
    expect({...links, Preferences.gameHost}, hosts, reason: reason);
    expect(policy, contains('np.ironhelmet.com'));
    expect(policy, contains('**Bitbucket**'));
    expect(policy, contains('**GitHub**'));
  });

  test('saved settings', () {
    expect(find(r"static const String _\w+ = '(\w+)'", read('lib/preferences.dart')), settings, reason: reason);
    expect('SharedPreferences.getInstance'.allMatches(code()), hasLength(1), reason: reason);
    expect(policy, contains('The address of the last game page you visited'));
    expect(policy, contains('Your button layout'));
    expect(policy, contains('Which version of this policy'));
  });

  test('what alerts save', () {
    expect(find(r'\.put\("(\w+)"', read('$kotlin/AlertStore.kt')), alertFields, reason: reason);
    expect(policy, contains("The game's ID, name and web address"));
    expect(policy, contains('Your API key for that game'));
    expect(policy, contains('which attacks you\'ve already been told about'));
    expect(policy, contains('When the game was last checked and will be checked next'));
    expect(policy, contains('Which alerts you chose'));
    expect(policy, contains('when the next production is'));
    expect(policy, contains('your technology levels'));
    expect(policy, contains('when your newest message arrived'));
  });

  test('only message alerts use the sign-in', () {
    // Reading it anywhere else needs the policy and the app's question to say so.
    expect('CookieManager'.allMatches(code()), hasLength(3), reason: reason);
    expect('SignIn.cookieFor'.allMatches(code()), hasLength(1), reason: reason);
    expect(read('$kotlin/AttackAlerts.kt'), contains('instanceFollowRedirects = false'), reason: reason);
    expect(policy, contains('Message alerts use your Neptune\'s Pride sign-in (your login cookie)'));
  });

  test('backups', () {
    // Android's own setting decides, except that alerts are always left out.
    expect(manifest, isNot(matches(RegExp('allowBackup|fullBackupContent|dataExtractionRules'))), reason: reason);
    expect(read('$kotlin/AlertStore.kt'), contains('File(context.noBackupFilesDir, "alerts.json")'), reason: reason);
    expect(policy, contains('The data saved for alerts is left out.'));
  });

  test('how often alerts check', () {
    final scan = read('$kotlin/Scan.kt');
    expect(scan, contains('!scan.isRunning -> 60 * MINUTE'), reason: reason);
    expect(policy, contains("**Games that are paused or haven't started:** about once an hour."));
    expect(scan, contains('scan.isTurnBased -> 30 * MINUTE'), reason: reason);
    expect(policy, contains('**Turn-based games:** about every 30 minutes.'));
    expect(scan, contains('scan.millisUntil(1)'), reason: reason);
    expect(scan, contains('warning - 60 * MINUTE'), reason: reason);
    expect(policy, contains('one extra check an hour before production'));
    expect(policy, contains('**Most games:** about once each tick.'));
    expect(read('$kotlin/AttackAlerts.kt'), contains('RETRY = 10 * 60_000L'), reason: reason);
    expect(policy, contains('tries again after about 10 minutes'));
  });
}
