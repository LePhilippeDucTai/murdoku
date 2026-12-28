#!/bin/bash
# Takes fresh screenshots of the app and renders the pictures of the README from them:
# docs/vitrine.png and docs/captures/*.png, at the root of the repository.
# Run it after any change to what the app looks like: app/tool/update_showcase.sh
set -euo pipefail
cd "$(dirname "$0")/.."
shots=$(mktemp -d)
trap 'rm -rf "$shots"' EXIT
SHOTS_DIR="$shots" flutter test test/screenshots_test.dart
node tool/make_showcase.js "$shots" ../docs
