# Changelog

Update `CHANGELOG.md` in the same commit as any change players would notice.
Don't wait to be asked. Players read it on Google Play and GitHub.

- Compare the version of its newest entry with the one on `origin/production`,
  which is the last release. If they match, or players already have that
  version, start a new entry above it and raise `version` in `pubspec.yaml` to
  match. Otherwise add to the newest entry.
- Raise the last number for fixes, the middle one for new features.
- Say what players can now do or what now works, in plain words. Leave out code,
  file names and internal changes. No links or prices: Google Play restricts them.
- Keep the entry under 500 characters. Shorten or merge older lines if needed.
- If players wouldn't notice the change, leave the changelog alone and give the
  pull request the `no changelog` label.

# Releases

- Pushing to `production` publishes to Google Play. Only do it, or run
  `build.yml` by hand, when the user has asked for that release.
- Never rename, move or replace `.github/workflows/build.yml`. Its run number is
  the app's version code, and Google Play rejects version codes that go down.
  Editing it is fine.
