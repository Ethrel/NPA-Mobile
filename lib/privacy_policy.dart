import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// What changed in each version of the policy that affects what happens to
/// players' data. Add one to tell players about it once after they update.
const _changes = {
  1: 'It describes exactly what this app keeps on your phone and who receives data when you play. It covers alerts about '
      'your games, which are new and stay off until you turn them on.',
  2: "It covers message alerts, which are new. They use your Neptune's Pride sign-in (login cookie) to check for messages "
      'while the app is closed. They stay off until you choose them, and the app asks you first.',
};

final int policyVersion = _changes.keys.last;

const String policyUrl = 'https://ethrel.github.io/NPA-Mobile/Privacy%20Policy.html';

const _channel = MethodChannel('npa_mobile/links');

/// Opens the privacy policy in the player's browser.
Future<void> openPrivacyPolicy(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await _channel.invokeMethod<void>('open', policyUrl);
  } catch (error) {
    if (error is! PlatformException && error is! MissingPluginException) rethrow;
    debugPrint("Couldn't open the privacy policy: $error");
    messenger.showSnackBar(const SnackBar(content: Text("Couldn't open a browser. The policy is at $policyUrl")));
  }
}

/// Tells players how the policy changed after version [since]. Only informs:
/// there's nothing to accept.
Future<void> showPolicyNotice(BuildContext context, {required int since}) => showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('The privacy policy has changed'),
        content: SingleChildScrollView(
          child: Text([for (final MapEntry(:key, :value) in _changes.entries) if (key > since) value].join('\n\n')),
        ),
        actions: [
          TextButton(onPressed: () => openPrivacyPolicy(context), child: const Text('Read the policy')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
