# Privacy Policy: Neptune's Pride Agent Mobile

*In effect from: {{date}}. [See previous versions](#previous-versions).*

This policy covers the Android app Neptune's Pride Agent Mobile ("NPA Mobile", or "the app"), made by Ethrel.

It applies to every version of the app. Where something only applies from a certain version, it says so. You can find your version in Android's settings, under Apps > NPA Mobile.

## The short version

- **I don't receive your game account, your messages, your API keys or anything you do in the app.** The app has no ads and no tracking of its own, and I don't run a server for it.
- The app opens the Neptune's Pride website and adds the Neptune's Pride Agent to it. Those are run by other people, who do receive data when you use them.
- Alerts are off by default, and while they're off they save nothing. If you turn them on for a game, the app saves that game's API key on your phone. Alerts send it only to Neptune's Pride, and turning alerts off deletes it from the alerts feature.
- Separately, the Agent sends API keys to its own server, whether or not you use alerts. See [who receives data](#who-receives-data-when-you-use-the-app).
- **Message alerts use your Neptune's Pride sign-in (your login cookie).** They're a separate choice, off by default, and the app asks you first. No other alerts use it.

## What the app keeps on your phone

**Always:**

- The address of the last game page you visited, so the app can reopen it.
- Your button layout.
- A copy of the Agent's code, in case its download fails.
- Which version of this policy the app last told you about.

**Kept by the game's website and the Agent, as in any web browser:**

- Cookies from the game's website, including the login cookie that keeps you signed in. The website may use cookies for other things too, as its [privacy policy](https://www.ironhelmet.com/privacy-policy) explains. The app doesn't add any cookies of its own.
- The Agent's own data, such as its settings, API keys and copies of game scans.

**Only while alerts are on:**

- The game's ID, name and web address.
- Your API key for that game.
- Which alerts you chose.
- When the game was last checked and will be checked next.
- For attack alerts: which attacks you've already been told about.
- For production alerts: when the next production is, and which one you've been warned about.
- For research alerts: your technology levels.
- For message alerts: when your newest message arrived. The messages themselves aren't saved.

## Alerts

Alerts were added in version 1.2.0. Older versions don't have them. They can tell you about attacks, production and research, and from version 1.3.0, messages from other players. They're optional, and you turn them on separately for each game and choose which ones you want. They need an API key, which lets the app see the game as you do.

While they're on, the app checks the game in the background, even when it's closed. How often depends on the game:

- **Most games:** about once each tick. A tick is one step of game time, when carriers move and the game updates. Its length is set by the game, and is often one hour, which means about 24 checks a day. Faster games have shorter ticks, so they're checked more often.
- **Turn-based games:** about every 30 minutes.
- **Games that are paused or haven't started:** about once an hour.

The app also checks when you turn alerts on or change them. If you choose the "Production soon" alert, there can be one extra check an hour before production.

If a check fails, the app tries again after about 10 minutes. If you're offline, it can wait until you're connected again. Android may delay checks to save battery.

Each time, the app sends the game's ID and your API key to Neptune's Pride (np.ironhelmet.com) over an encrypted connection. The alerts feature doesn't send them to me or anyone else.

### Message alerts and your sign-in

Message alerts were added in version 1.3.0. Your API key can't see messages, so these alerts use your Neptune's Pride sign-in instead. That's the login cookie the game's website saves in the app's browser so that you stay signed in. It's more powerful than an API key: a key can only look at a game, but a sign-in can do anything you can do in the game.

The app asks you before it turns message alerts on for a game. While they're on:

- Each check also asks Neptune's Pride for the newest messages in that game. The app makes this request itself, in the background and separately from the game page. It sends your login cookie, along with any other cookies the game's website has set for that address, just as a browser would. They aren't sent to me or anyone else.
- The app reads your sign-in from its browser each time and doesn't make another copy of it. If Neptune's Pride renews it, the app's browser keeps the new one, as it does when you play.
- The answer includes what the messages say. The app uses the sender's name and the subject for the notification, and saves only when the newest message arrived.
- The app doesn't mark messages as read, send messages or do anything else with your sign-in.

If you sign out, message alerts turn themselves off at the next check and tell you.

### What notifications show

Notifications can show star names, other players' in-game names, ship counts, your credits, your technology levels and the subjects of messages. If your phone hides sensitive content on the lock screen, only the game's name and a short title show there. Other apps and devices that you've allowed to read your notifications, such as a watch, can see them too.

The Agent separately sends API keys to its own server. See "Neptune's Pride Agent" below.

## Who receives data when you use the app

**Neptune's Pride (Iron Helmet Games)** runs the game and your account. It receives what you enter and do in the game, including your email address, user ID, in-game messages and moves, and it holds any purchase history on your account. See the [Iron Helmet Games privacy policy](https://www.ironhelmet.com/privacy-policy).

**Neptune's Pride Agent** is a separate project that the app loads into the game. It sends game API keys, game numbers, your player number, usage counts and error reports to its own server, which is hosted by Google Firebase. This happens whether or not you use alerts. For example, when you make an API key in a game, the Agent sends that key to its server. I don't run the Agent or have access to its server. To ask about it, contact the [Agent project](https://github.com/anicolao/npa).

**imgbb** receives a screenshot of your game map only if you use the Agent's screenshot action, which needs your own imgbb key.

**Bitbucket** hosts the Agent's code, which the app downloads. No account or game data is sent there.

**GitHub** hosts this policy. The app opens it in your browser if you tap a link to it.

Like any website, each of these can see your IP address and basic details about your device or browser. The Agent is updated by its authors, so what it sends may change. I'll update this policy when I learn of a change.

**What I can see:** Google Play gives me statistics and crash reports about the app. They don't include your game account or API keys. If you contact me, I also see what you send.

I don't sell your data.

## Backups

Android may include the app's settings and browser data, which can include your Neptune's Pride sign-in, in your own Google backup, if you have backups turned on. The data saved for alerts is left out.

## Security

The app connects to the game over HTTPS, and it only sends your alerts key, and your sign-in for message alerts, to the game's own HTTPS address. Android keeps the app's files private from other apps. No method of storing or sending data is completely secure.

## Deleting your data

- **Alerts:** turn alerts off for a game to delete what they saved for it. This also happens at the next check after a game ends. If a key stops working, checks stop, but the entry stays until you turn alerts off or make a new key.
- **Your sign-in:** turning off message alerts stops them using it, but doesn't sign you out. To remove it from the app, sign out of the game or clear the app's storage.
- **Everything the app keeps on your phone:** clear the app's storage in Android's settings, or uninstall the app. You can manage backups in your Google account.
- **Your Neptune's Pride account, or data held by the Agent:** see [Account and data deletion](https://ethrel.github.io/NPA-Mobile/Account%20Deletion.html).

I don't hold your account or game data, so there is nothing for me to delete.

## Children

The app isn't directed at children under 13.

## Changes

If this policy changes, I'll post the new version on this page, update the date at the top and link to the old version below. If a change affects what happens to your data, the app will also show you a notice after it updates. If a new feature needs to save or send more of your data, it will stay off until you turn it on.

### Previous versions

| In effect | App versions released | What changed |
| --- | --- | --- |
| From {{date}} (this version) | 1.2.0 and later | Added a support email address. Nothing about your data changed. [Compare side by side with the version before]({{comparison}}). |
| December 28, 2026 (first version) | 1.2.0 and later | [Read the first 1.2.0 policy](Privacy%20Policy%202026-12-28.html). Rewritten to describe what this app does. Added alerts, and named the other services that receive data. [Compare side by side with the 2023 policy](https://github.com/Ethrel/NPA-Mobile/commit/5652f63604d5fde81775a20e4fea9e748b66fa55?diff=split). |
| June 30, 2023 to December 28, 2026 | Before 1.2.0 | [Read the 2023 policy](Privacy%20Policy%202023-06-30.html). It was a general template and didn't describe the app in detail. |

You can also see [every change ever made to this page](https://github.com/Ethrel/NPA-Mobile/commits/gh-pages/Privacy%20Policy.md) on GitHub, word for word.

## Contact

Email [ethrel1024@gmail.com](mailto:ethrel1024@gmail.com), or ask a question on [GitHub](https://github.com/Ethrel/NPA-Mobile/issues), where posts are public. Please don't include API keys or passwords.
