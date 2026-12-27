import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Raise it when a change to the policy affects what happens to players' data,
/// to tell them about it once after they update.
const int policyVersion = 2;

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

/// Tells players that the policy changed. Only informs: there's nothing to accept.
Future<void> showPolicyNotice(BuildContext context) => showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('The privacy policy has changed'),
        content: const Text("It now covers message alerts, which are new. They use your Neptune's Pride sign-in to check "
            'for messages while the app is closed. They stay off until you choose them, and the app asks you first.'),
        actions: [
          TextButton(onPressed: () => openPrivacyPolicy(context), child: const Text('Read the policy')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
