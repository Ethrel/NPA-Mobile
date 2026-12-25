import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neptunes_pride_agent_mobile/agent_assets.dart';
import 'package:neptunes_pride_agent_mobile/game_controller.dart';
import 'package:neptunes_pride_agent_mobile/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

const _home = 'https://np.ironhelmet.com';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeWebView webView;
  late Preferences preferences;
  late int messages;

  Future<void> start({String? lastVisited}) async {
    SharedPreferences.setMockInitialValues({if (lastVisited != null) 'lastVisitedURI': lastVisited});
    preferences = await Preferences.load();
    final platform = _FakePlatform();
    WebViewPlatform.instance = platform;
    messages = 0;
    final cache = Directory.systemTemp.createTempSync('npam_test');
    addTearDown(() => cache.deleteSync(recursive: true));
    GameController(
      preferences: preferences,
      agent: AgentAssetLoader(
        baseUri: Uri.parse('https://agent.example/'),
        cacheDirectory: cache,
        client: MockClient((_) async => http.Response('', 404)),
      ),
      onShopBlocked: () => messages++,
    );
    await pumpEventQueue();
    webView = platform.webView;
  }

  test('recognises only the shop screens', () {
    expect(isShopPage('$_home/#buy_premium'), isTrue);
    expect(isShopPage('$_home/#buy_credits'), isTrue);
    expect(isShopPage('$_home/#main_menu'), isFalse);
    expect(isShopPage('$_home/#buy_gift'), isFalse);
    expect(isShopPage('$_home/game/123'), isFalse);
    expect(isShopPage(_home), isFalse);
  });

  test('refuses to load a shop page, and stays where it is', () async {
    await start(lastVisited: '$_home/game/123');
    final decision = await webView.delegate.onNavigationRequest!(
      const NavigationRequest(url: '$_home/#buy_premium', isMainFrame: true),
    );
    expect(decision, NavigationDecision.prevent);
    expect(messages, 1);
    expect(webView.loaded, ['$_home/game/123']);
  });

  test('goes back to the previous screen from a shop # link', () async {
    await start();
    webView.delegate.onUrlChange!(const UrlChange(url: '$_home/#settings'));
    webView.delegate.onUrlChange!(const UrlChange(url: '$_home/#buy_credits'));
    expect(messages, 1);
    expect(webView.loaded.last, '$_home/#settings');
    expect(preferences.lastVisitedUrl, '$_home/#settings');
  });

  test('does not start on a shop page saved by an older version', () async {
    await start(lastVisited: '$_home/#buy_premium');
    expect(webView.loaded, [_home]);
    expect(messages, 0);
  });

  test('still opens the rest of the game', () async {
    await start();
    final decision = await webView.delegate.onNavigationRequest!(
      const NavigationRequest(url: '$_home/game/123', isMainFrame: true),
    );
    expect(decision, NavigationDecision.navigate);
    webView.delegate.onUrlChange!(const UrlChange(url: '$_home/game/123'));
    expect(preferences.lastVisitedUrl, '$_home/game/123');
    expect(messages, 0);
  });
}

class _FakePlatform extends WebViewPlatform {
  late _FakeWebView webView;

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) =>
      webView = _FakeWebView(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) =>
      _FakeNavigationDelegate(params);
}

class _FakeWebView extends PlatformWebViewController {
  _FakeWebView(super.params) : super.implementation();

  late _FakeNavigationDelegate delegate;
  final List<String> loaded = [];

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams javaScriptChannelParams) async {}

  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async =>
      delegate = handler as _FakeNavigationDelegate;

  @override
  Future<void> loadRequest(LoadRequestParams params) async => loaded.add(params.uri.toString());
}

class _FakeNavigationDelegate extends PlatformNavigationDelegate {
  _FakeNavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? onNavigationRequest;
  UrlChangeCallback? onUrlChange;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback callback) async => onNavigationRequest = callback;

  @override
  Future<void> setOnUrlChange(UrlChangeCallback callback) async => onUrlChange = callback;

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback onWebResourceError) async {}
}
