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

# Privacy policy

Check every change in what the app does against `site/Privacy Policy.md`. If the
policy needs to change, change it in the same release.

- This covers anything the app saves, sends, deletes or asks permission for, and
  how often it checks games. `test/privacy_facts_test.dart` catches some of it.
- If the policy is still accurate but the pull request check asks about it, give
  the pull request the `policy checked` label.
- When changing a policy that's already released, save the published version as
  `site/Privacy Policy <its date>.md` and add a row under Previous versions.
  Raise `policyVersion` in `lib/privacy_policy.dart` and update its notice if
  the change affects what happens to players' data.
- Leave the `{{date}}` and `{{comparison}}` placeholders for the current version.
  The release fills them in and publishes the page.

# Releases

- Pushing to `production` publishes to Google Play. Only do it, or run
  `build.yml` by hand, when the user has asked for that release.
- Never rename, move or replace `.github/workflows/build.yml`. Its run number is
  the app's version code, and Google Play rejects version codes that go down.
  Editing it is fine.
