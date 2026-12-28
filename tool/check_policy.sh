#!/usr/bin/env bash
# Fails if code that saves or sends data changed since <base> but the privacy
# policy didn't, or if a changed policy doesn't keep the version it replaces.
# Usage: tool/check_policy.sh <base> [--policy-checked], with a base such as origin/master
set -euo pipefail

policy='site/Privacy Policy.md'
code=(
  lib/agent_assets.dart lib/attack_alerts.dart lib/game_controller.dart lib/preferences.dart lib/privacy_policy.dart
  assets/scripts android/app/src/main/kotlin android/app/src/main/AndroidManifest.xml
)

if [ "${2:-}" != --policy-checked ] && ! git diff --quiet "$1...HEAD" -- "${code[@]}" &&
  git diff --quiet "$1...HEAD" -- "$policy"; then
  echo "::error::Code that saves or sends data changed, but the privacy policy didn't. Update '$policy', or label the pull request 'policy checked' if it's still accurate."
  exit 1
fi

# production holds the last release, so its policy is the one players have.
released=origin/production
if git cat-file -e "$released:$policy" 2>/dev/null && ! git diff --quiet "$released" HEAD -- "$policy"; then
  copies() { git ls-tree --name-only "$1" -- site/ | grep -c '^site/Privacy Policy [0-9-]*\.md$' || true; }
  rows() { git show "$1:$policy" | sed -n '/^### Previous versions/,$p' | grep -c '^| [A-Z]' || true; }
  if [ "$(copies HEAD)" -le "$(copies "$released")" ] || [ "$(rows HEAD)" -le "$(rows "$released")" ]; then
    echo "::error::The privacy policy changed since the last release. Save the published version as 'site/Privacy Policy <its date>.md', add a row for it under Previous versions, and raise policyVersion in lib/privacy_policy.dart."
    exit 1
  fi
fi
echo "The privacy policy has been considered."
