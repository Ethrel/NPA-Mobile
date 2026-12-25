#!/usr/bin/env bash
# Fails if the app changed since <base> but its changelog didn't.
# Usage: tool/check_changelog.sh <base>, such as origin/master
set -euo pipefail

app=(lib icons Logo android/app/src)
if git diff --quiet "$1...HEAD" -- "${app[@]}"; then
  echo "The app hasn't changed."
  exit
fi

if git diff --quiet "$1...HEAD" -- CHANGELOG.md; then
  echo "::error::The app changed, but CHANGELOG.md didn't. Add what players will notice, or label the pull request 'no changelog'."
  exit 1
fi

# production holds the last release. It doesn't exist before the first one.
version() { git show "$1:pubspec.yaml" | sed -n 's/^version: *//p' | tr -d '\r'; }
if git rev-parse --quiet --verify origin/production >/dev/null && [ "$(version HEAD)" = "$(version origin/production)" ]; then
  echo "::error::$(version HEAD) is already released. Start a new entry in CHANGELOG.md and raise the version in pubspec.yaml."
  exit 1
fi
echo "The changelog is up to date."
