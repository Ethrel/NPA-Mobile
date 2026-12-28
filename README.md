# Neptune's Pride Agent Mobile

> [!IMPORTANT]
> ## Temporarily off Google Play
> The app is unpublished on Google Play for now. In the EU and UK, Google can show a solo developer's home address on the app's store page, and the app is staying off the store until that's worked out.
>
> **Already have the app?** It keeps working. You don't need to do anything.
>
> **New here?** Download the APK from the [latest release](https://github.com/Ethrel/NPA-Mobile/releases/latest).

A mobile app that simply loads [Neptune's Pride (NP)](https://np.ironhelmet.com) in a webview and force-injects the client code from [Neptune's Pride Agent (NPA)](https://github.com/anicolao/npa) ([Stable Extension](https://chrome.google.com/webstore/detail/neptunes-pride-agent/gpcdekpemhpdcacfnafnflnlakelfefh) | [Alpha Extension](https://chrome.google.com/webstore/detail/neptunes-pride-agent-%CE%AC%CE%BB%CF%86%CE%B1/ndfajnjbmlanogpddbbjbbcoahhomaba)). Note that the injected code is the latest code that exists on the github, and as such, most closely resembles the alpha edition extension.

This is simply a glue project, glueing the two together. The app downloads the latest Agent each time it starts, so Agent updates arrive without an app update.

[What's new](CHANGELOG.md)

# A Quick Note on Privacy
This project does not and will not send your personal information to its developer. It is mostly a pass-through for Neptune's Pride, acting as essentially a glorified web browser.

Alerts are the one exception to "pass-through", and they're off until you turn them on for a game. The app then keeps that game's API key on your phone, and uses it to check the game in the background. Alerts send the key only to Neptune's Pride itself; the Agent handles keys separately, and sends them to its own server whether or not you use alerts. While alerts are off for every game, the app saves none of this, and turning them off deletes it.

Message alerts are a separate choice, because they also use your sign-in to the game (login cookie). The app asks before it turns them on, sends the sign-in only to Neptune's Pride, and doesn't save another copy of it or what your messages say.

As in any browser, the game's website and the Agent keep their own data in the app, such as your sign-in and the Agent's list of API keys.

# Why
Mobile browser offerings seem to generally not allow extensions, or some required part of the extension API is missing. I could not get NPA to run on mobile, which made me feel blind when accessing at work or on-the-go. Knowing the basics of how extensions and mobile apps work, I figured I could glue the two together forcibly, thus this project.

# NOTE
This project was created solely for my own use. PRs and bug reports are welcome, though I don't plan on providing any major level of support. For the most part, this project is provided as-is.

# Account Data
To see more information about account data, see [The Account Deletion Page](https://ethrel.github.io/NPA-Mobile/Account%20Deletion.html)

## Buying premium
Neptune's Pride premium and Galactic Credits can't be bought inside this app, because
of Google Play's payment rules. You can buy them on the
[official Neptune's Pride website](https://np.ironhelmet.com). Anything already on
your account works in the app.

# Development
Needs Flutter 3.38.5. Debug builds install as a separate app, "NPA Debug".

```
flutter run
flutter analyze
flutter test
node --test test/shop_block_test.mjs test/play_apk_test.mjs test/find_game_test.mjs test/npam_inject_test.mjs test/publish_policy_test.mjs test/agent_hosts_test.mjs
cd android; ./gradlew :app:testDebugUnitTest
```

- `lib/`: the app. `game_controller.dart` loads the game and injects the Agent, `action_info.dart` lists the Agent's actions with their names and icons, and `widgets/` has the button bar and tray.
- `android/app/src/main/kotlin/`: alerts. `Scan.kt` works out what's happening in a game, and `AttackAlerts.kt` checks games in the background and notifies the player.
- `assets/`: icons, and the scripts that run inside the game's pages.
- `art/`: sources for the logo and launcher icons.
- `tool/`: scripts for the changelog, privacy policy and releases.
- `site/`: the privacy policy. Releases copy it to the website and fill in its date and link.

`master` is the release candidate. Pushing to `production` builds the app, uploads it to Google Play as a draft to send for review in Play Console, and drafts a GitHub release with the APK that Google signed. Changes that players would notice go in `CHANGELOG.md`.

# Credits
The swords and explosion icons are from Google's [Material Symbols](https://fonts.google.com/icons), under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
