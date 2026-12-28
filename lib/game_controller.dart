import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'agent_assets.dart';
import 'attack_alerts.dart';
import 'preferences.dart';
import 'quick_action.dart';

/// Whether [url] is a page the app may navigate to.
bool isGameSite(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host == Preferences.gameHost;
}

/// Whether [url] is a game, where the Agent runs.
bool isGamePage(String url) => isGameSite(url) && Uri.parse(url).path.contains('/game/');

/// Whether [url] opens one of the game's shop screens, where players can buy
/// premium or credits. Google Play doesn't allow those inside the app.
bool isShopPage(String url) => const {'buy_premium', 'buy_credits'}.contains(Uri.tryParse(url)?.fragment);

/// Fixes for the Agent's own styles. The "Hotkey" heading of its menu covers the
/// buttons that close the menu, so let taps through.
const String agentFixesCss = '.side_menu > .txt_right { pointer-events: none; }';

/// Script that adds [css] to the current page.
String cssInjectionScript(String css) => '''
(function () {
  const style = document.createElement('style');
  style.textContent = ${jsonEncode(css)};
  document.head.appendChild(style);
})();
''';

/// Script that triggers an Agent [hotkey]. For a [report], it then opens the
/// Agent's UI to show it, as the Agent's own report buttons do.
String hotkeyScript(String hotkey, {bool report = false}) =>
    'Mousetrap.trigger(${jsonEncode(hotkey)});${report ? 'Mousetrap.trigger("`");' : ''}';

/// Loads Neptune's Pride in a web view and injects the Agent into game pages.
class GameController {
  GameController({
    required this.preferences,
    required this.agent,
    this.onHotkeys,
    this.onAgentUnavailable,
    this.onShopBlocked,
    this.onOpenGame,
    this.needsKey,
  }) {
    unawaited(_start());
  }

  final Preferences preferences;
  final AgentAssetLoader agent;

  /// Called with a JSON list of the Agent's hotkeys once a game is ready.
  final ValueChanged<String>? onHotkeys;

  /// Called when a game page has loaded but the Agent couldn't be.
  final VoidCallback? onAgentUnavailable;

  /// Called when the player was kept out of the game's shop.
  final VoidCallback? onShopBlocked;

  /// Called with the open game each time the app learns its API key.
  final ValueChanged<OpenGame>? onOpenGame;

  /// Whether to look up the API key of the game page at a URL as it loads.
  /// Otherwise the app only does so in [findOpenGame].
  final Future<bool> Function(String url)? needsKey;

  final WebViewController webView = _createWebView();

  static WebViewController _createWebView() {
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      return WebViewController.fromPlatformCreationParams(WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      ));
    }
    return WebViewController();
  }

  Future<void> _start() async {
    // Start the download now so it overlaps the page load. Errors are handled
    // when the result is used, in _onPageFinished.
    agent.load().ignore();

    await webView.setJavaScriptMode(JavaScriptMode.unrestricted);
    await webView.addJavaScriptChannel(
      'NpamHotkeys',
      onMessageReceived: (message) => onHotkeys?.call(message.message),
    );
    await webView.addJavaScriptChannel('NpamGame', onMessageReceived: _onGameMessage);
    await webView.addJavaScriptChannel('NpamShop', onMessageReceived: (_) => onShopBlocked?.call());
    await webView.setNavigationDelegate(NavigationDelegate(
      onPageStarted: (_) => _blockShop(),
      onPageFinished: _onPageFinished,
      onNavigationRequest: _onNavigationRequest,
      onUrlChange: _onUrlChange,
      onWebResourceError: (error) => debugPrint('Failed to load ${error.url}: ${error.description}'),
    ));

    final platform = webView.platform;
    if (platform is AndroidWebViewController) {
      await AndroidWebViewController.enableDebugging(!kReleaseMode);
      await platform.setMediaPlaybackRequiresUserGesture(false);
      // Without this, Android ignores the 480 pixel page width the game asks for
      // on phones, and cuts off the right side.
      await platform.setUseWideViewPort(true);
    }

    // Older versions of the app could save a shop page.
    if (isShopPage(preferences.lastVisitedUrl)) preferences.lastVisitedUrl = 'https://${Preferences.gameHost}';
    await _openLastVisited();
  }

  Future<void> _openLastVisited() => webView.loadRequest(Uri.parse(preferences.lastVisitedUrl));

  Future<void> reload() => webView.reload();

  /// Opens the game page [url], unless it's already open.
  Future<void> open(String url) async {
    if (!isGamePage(url) || Uri.tryParse(await webView.currentUrl() ?? '')?.path == Uri.parse(url).path) return;
    await webView.loadRequest(Uri.parse(url));
  }

  Completer<OpenGame?>? _openGame;

  /// The game that's open, or null outside a game or before it has loaded.
  Future<OpenGame?> findOpenGame() async {
    if (!isGamePage(await webView.currentUrl() ?? '')) return null;
    final result = _openGame = Completer();
    await _runScript('assets/scripts/find_game.js');
    return result.future.timeout(const Duration(seconds: 5), onTimeout: () => null);
  }

  void _onGameMessage(JavaScriptMessage message) {
    final game = OpenGame.fromJson(message.message);
    // The key may only ever go to the game's own site, over HTTPS.
    if (game != null && !isGamePage(game.url)) return;
    if (_openGame case final waiting? when !waiting.isCompleted) waiting.complete(game);
    if (game != null) onOpenGame?.call(game);
  }

  /// Opens the game's own options, where players make an API key.
  Future<void> openGameOptions() =>
      webView.runJavaScript('NeptunesPride.npui.trigger("show_screen", "options");');

  /// Runs [action], and returns whether it could. The Agent's actions only work
  /// in a game.
  Future<bool> run(QuickAction action) async {
    final hotkey = action.hotkey;
    if (hotkey == null) {
      await reload();
      return true;
    }
    if (!isGamePage(await webView.currentUrl() ?? '')) return false;
    try {
      await webView.runJavaScript(hotkeyScript(hotkey, report: action.info.isReport));
      return true;
    } on PlatformException catch (error) {
      debugPrint('Hotkey $hotkey failed: $error');
      return false;
    }
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    if (isShopPage(request.url)) {
      onShopBlocked?.call();
      return NavigationDecision.prevent;
    }
    if (isGameSite(request.url)) return NavigationDecision.navigate;
    debugPrint('Blocked navigation to ${request.url}');
    return NavigationDecision.prevent;
  }

  void _onUrlChange(UrlChange change) {
    final url = change.url;
    if (url == null || !isGameSite(url)) return;
    if (isShopPage(url)) {
      // A # link within the page, which isn't a navigation request. The last
      // visited page is the one the player was on before it.
      onShopBlocked?.call();
      unawaited(_openLastVisited());
      return;
    }
    preferences.lastVisitedUrl = url;
  }

  /// Runs both when a page starts, to be ready before it draws anything, and
  /// when it finishes, in case the first was too early. The script runs once.
  Future<void> _blockShop() => _runScript('assets/scripts/shop_block.js');

  Future<void> _runScript(String asset) async {
    try {
      await webView.runJavaScript(await rootBundle.loadString(asset));
    } on PlatformException catch (error) {
      debugPrint('$asset failed: $error');
    }
  }

  Future<void> _onPageFinished(String url) async {
    await _blockShop();
    await _runScript('assets/scripts/page_width.js');
    if (!isGamePage(url)) return;

    final AgentAssets assets;
    try {
      assets = await agent.load();
    } catch (_) {
      onAgentUnavailable?.call();
      return;
    }

    try {
      await _injectAgent(assets);
    } on PlatformException catch (error) {
      debugPrint('Agent injection failed: $error');
    }
  }

  Future<void> _injectAgent(AgentAssets assets) async {
    // The page may have changed while the Agent was downloading, and Android
    // can report the same page as finished more than once.
    final claimed = await webView.runJavaScriptReturningResult('''
(function () {
  if (window.npamInjected || !location.pathname.includes('/game/')) return 0;
  window.npamInjected = true;
  return 1;
})()
''');
    if (claimed != 1) return;

    await webView.runJavaScript(cssInjectionScript('${assets.css}\n$agentFixesCss'));
    await webView.runJavaScript(assets.js);
    await webView.runJavaScript(await rootBundle.loadString('assets/scripts/npam_inject.js'));
    if (await needsKey?.call(await webView.currentUrl() ?? '') ?? false) {
      await _runScript('assets/scripts/find_game.js');
    }
  }
}
