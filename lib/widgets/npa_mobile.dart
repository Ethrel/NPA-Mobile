import 'dart:io';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../action_catalog.dart';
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
  late final ActionCatalog _catalog = ActionCatalog(widget.preferences);

  late final GameController _game = GameController(
    preferences: widget.preferences,
    agent: AgentAssetLoader(
      baseUri: Uri.parse(widget.preferences.agentBaseUrl),
      // Private to the app on Android and iOS, and cleared by app updates.
      cacheDirectory: Directory.systemTemp,
    ),
    onHotkeys: _catalog.updateHotkeys,
    onAgentUnavailable: _showAgentUnavailable,
    onShopBlocked: _showShopBlocked,
  );

  // Kept so that opening the bar doesn't rebuild the web view.
  late final Widget _webView = WebViewWidget(controller: _game.webView);

  bool _barVisible = false;
  bool _trayOpen = false;

  @override
  void dispose() {
    _catalog.dispose();
    super.dispose();
  }

  void _setBarVisible(bool visible) => setState(() {
        _barVisible = visible;
        _trayOpen = false;
      });

  void _onAction(QuickAction action) {
    _game.run(action);
    if (action.closesBar) _setBarVisible(false);
  }

  void _showAgentUnavailable() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text("Couldn't download Neptune's Pride Agent."),
      action: SnackBarAction(label: 'Retry', onPressed: _game.reload),
    ));
  }

  void _showShopBlocked() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        // Google Play allows naming the website, but not a link, button or price.
        content: Text("Premium and credits can't be bought in this app. "
            "Anything you buy on the Neptune's Pride website will work here."),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Keeps the game clear of the camera. The system bars are hidden, so
          // the bottom needs no space.
          SafeArea(bottom: false, child: _webView),
          Align(
            alignment: Alignment.bottomCenter,
            child: QuickActionBar(
              catalog: _catalog,
              visible: _barVisible,
              trayOpen: _trayOpen,
              onTrayToggled: (open) => setState(() => _trayOpen = open),
              showLabels: widget.preferences.labelsVisible,
              onAction: _onAction,
            ),
          ),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _catalog,
        builder: (context, child) => Padding(
          padding: EdgeInsets.only(
            bottom: 10 +
                QuickActionBar.heightFor(MediaQuery.sizeOf(context), _catalog.pinned.length, trayOpen: _trayOpen),
          ),
          child: child,
        ),
        child: FloatingActionButton(
          onPressed: () => _setBarVisible(!_barVisible),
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
