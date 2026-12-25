# Neptune's Pride Agent Mobile
[Neptune's Pride Agent Mobile](https://play.google.com/store/apps/details?id=net.ethrel.npa_mobile)

A mobile app that simply loads [Neptune's Pride (NP)](https://np.ironhelmet.com) in a webview and force-injects the client code from [Neptune's Pride Agent (NPA)](https://github.com/anicolao/npa) ([Stable Extension](https://chrome.google.com/webstore/detail/neptunes-pride-agent/gpcdekpemhpdcacfnafnflnlakelfefh) | [Alpha Extension](https://chrome.google.com/webstore/detail/neptunes-pride-agent-%CE%AC%CE%BB%CF%86%CE%B1/ndfajnjbmlanogpddbbjbbcoahhomaba)). Note that the injected code is the latest code that exists on the github, and as such, most closely resembles the alpha edition extension.

This is simply a glue project, glueing the two together.

The goal is to watch NPA's github, auto-update the inject code, build, and deploy to the play store automatically.

# A Quick Note on Privacy
This project does not and will not store or upload any personal information on it's own. It is simply a pass-through for Neptune's Pride, acting as essentially a glorified web browser.

# Why
Mobile browser offerings seem to generally not allow extensions, or some required part of the extension API is missing. I could not get NPA to run on mobile, which made me feel blind when accessing at work or on-the-go. Knowing the basics of how extensions and mobile apps work, I figured I could glue the two together forcibly, thus this project.

# NOTE
This project was created solely for my own use. PRs and bus reports are welcome, though I don't plan on providing any major level of support. For the most part, this project is provided as-is.

# Account Data
To see more information about account data, see [The Account Deletion Page](https://ethrel.github.io/NPA-Mobile/pages/Account%20Deletion.md)

## Buying premium
Neptune's Pride premium and Galactic Credits can't be bought inside this app, because
of Google Play's payment rules. You can buy them on the
[official Neptune's Pride website](https://np.ironhelmet.com). Anything already on
your account works in the app.
