import 'package:flutter_test/flutter_test.dart';
import 'package:neptunes_pride_agent_mobile/game_controller.dart';

void main() {
  test('only allows https pages on the game host', () {
    expect(isGameSite('https://np.ironhelmet.com/game/123'), isTrue);
    expect(isGameSite('https://np.ironhelmet.com'), isTrue);
    expect(isGameSite('http://np.ironhelmet.com'), isFalse);
    expect(isGameSite('https://np.ironhelmet.com.evil.example/'), isFalse);
    expect(isGameSite('https://np.ironhelmet.com@evil.example/'), isFalse);
    expect(isGameSite('about:blank'), isFalse);
  });

  test('knows which pages are games', () {
    expect(isGamePage('https://np.ironhelmet.com/game/123'), isTrue);
    expect(isGamePage('https://np.ironhelmet.com/game/123#inbox'), isTrue);
    expect(isGamePage('https://np.ironhelmet.com/#main_menu'), isFalse);
    expect(isGamePage('https://evil.example/game/123'), isFalse);
    expect(isGamePage(''), isFalse);
  });

  test('opens the Agent UI after a report', () {
    expect(hotkeyScript('e', report: true), 'Mousetrap.trigger("e");Mousetrap.trigger("`");');
  });

  test('escapes values put into scripts', () {
    expect(hotkeyScript("'"), 'Mousetrap.trigger("\'");');
    expect(hotkeyScript(r'"\'), r'Mousetrap.trigger("\"\\");');
    expect(cssInjectionScript('a::after { content: "→"; }\n'), contains(r'"a::after { content: \"→\"; }\n"'));
  });
}
