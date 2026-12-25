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
  TraySize _tray = TraySize.closed;

  @override
  void dispose() {
    _catalog.dispose();
    super.dispose();
  }

  void _setBarVisible(bool visible) => setState(() {
        _barVisible = visible;
        _tray = TraySize.closed;
      });

  void _setTray(TraySize size) => setState(() => _tray = size);

  Future<void> _onAction(QuickAction action) async {
    // Takes the keyboard's focus back too: the Agent can only copy text while
    // the game has it.
    FocusScope.of(context).unfocus();
    if (!action.info.staysOpen) {
      _setBarVisible(false);
    } else if (_tray == TraySize.full) {
      // Show the map that the action changes.
      _setTray(TraySize.half);
    }
    if (!await _game.run(action)) {
      _showMessage('Open a game to use ${action.name}.');
    } else if (action.info.copies) {
      _showMessage('Copied. Paste it into a spreadsheet.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(_snackBar(message));
  }

  /// Above the bar, so its buttons can still be used.
  SnackBar _snackBar(String message, {SnackBarAction? action}) => SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(12, 0, 12, 8 + QuickActionBar.heightOf(context)),
      );

  void _showAgentUnavailable() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(_snackBar(
      "Couldn't download Neptune's Pride Agent.",
      action: SnackBarAction(label: 'Retry', onPressed: _game.reload),
    ));
  }

  // Google Play allows naming the website, but not a link, button or price.
  void _showShopBlocked() => _showMessage("Premium and credits can't be bought in this app. "
      "Anything you buy on the Neptune's Pride website will work here.");

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back closes the tray, then the bar, before it leaves the app.
      canPop: !_barVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _tray == TraySize.closed ? _setBarVisible(false) : _setTray(TraySize.closed);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // Keeps the game clear of the camera. The system bars are hidden, so
            // the bottom needs no space.
            SafeArea(bottom: false, child: _webView),
            SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: QuickActionBar(
                  catalog: _catalog,
                  visible: _barVisible,
                  tray: _tray,
                  onVisibleChanged: _setBarVisible,
                  onTrayChanged: _setTray,
                  showLabels: widget.preferences.labelsVisible,
                  onAction: _onAction,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
