import 'dart:io';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../agent_assets.dart';
import '../game_controller.dart';
import '../preferences.dart';
import '../quick_action.dart';
import 'quick_action_bar.dart';

/// The app's only screen: the game, with the quick action bar on top.
class NPAMobile extends StatefulWidget {
  const NPAMobile({super.key, required this.preferences});

  final Preferences preferences;

  @override
  State<NPAMobile> createState() => _NPAMobileState();
}

class _NPAMobileState extends State<NPAMobile> {
  late final GameController _game = GameController(
    preferences: widget.preferences,
    agent: AgentAssetLoader(
      baseUri: Uri.parse(widget.preferences.agentBaseUrl),
      // Private to the app on Android and iOS, and cleared by app updates.
      cacheDirectory: Directory.systemTemp,
    ),
    onAgentUnavailable: _showAgentUnavailable,
  );

  // Kept so that opening the bar doesn't rebuild the web view.
  late final Widget _webView = WebViewWidget(controller: _game.webView);

  bool _barVisible = false;

  void _toggleBar() => setState(() => _barVisible = !_barVisible);

  void _onAction(QuickAction action) {
    final hotkey = action.hotkey;
    if (hotkey == null) {
      _game.reload();
    } else {
      _game.triggerHotkey(hotkey);
    }
    if (action.closesBar) setState(() => _barVisible = false);
  }

  void _showAgentUnavailable() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text("Couldn't download Neptune's Pride Agent."),
      action: SnackBarAction(label: 'Retry', onPressed: _game.reload),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final barHeight = QuickActionBar.buttonSizeFor(MediaQuery.sizeOf(context).width);
    return Scaffold(
      body: Stack(
        children: [
          _webView,
          Align(
            alignment: Alignment.bottomCenter,
            child: QuickActionBar(
              visible: _barVisible,
              showLabels: widget.preferences.labelsVisible,
              onAction: _onAction,
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: barHeight + 10),
        child: FloatingActionButton(
          onPressed: _toggleBar,
          mini: true,
          tooltip: 'Quick Actions',
          backgroundColor: Colors.black,
          child: Image.asset('Logo/Logo-192x192.png'),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndDocked,
    );
  }
}
