#!/bin/bash
# Gives every build its own version, for the steps that follow and inside the app.
# - On a release tag: the tag without its "v" (v1.2.0 -> 1.2.0).
# - Otherwise: the major and minor numbers of the latest release tag, or of pubspec.yaml before
#   the first release, then the run number (1.2.57). It grows with every run.
# Runs from app/.
set -eu
if [ "${GITHUB_REF_TYPE:-}" = tag ]; then
  VERSION="${GITHUB_REF_NAME#v}"
else
  # The checkout holds no tags, so ask the server. A failure here must stop the build.
  TAGS="$(git ls-remote --tags --refs origin 'v*')"
  BASE="$(printf '%s\n' "$TAGS" | sed -nE 's|.*refs/tags/v([0-9]+\.[0-9]+)\.[0-9]+$|\1|p' | sort -t. -k1,1n -k2,2n | tail -1)"
  if [ -z "$BASE" ]; then
    BASE="$(sed -nE 's/^version: *([0-9]+\.[0-9]+)\..*/\1/p' pubspec.yaml)"
  fi
  VERSION="$BASE.$GITHUB_RUN_NUMBER"
fi
{
  echo "VERSION=$VERSION"
  echo "BUILD_FLAGS=--build-name=$VERSION --build-number=$GITHUB_RUN_NUMBER"
} >> "$GITHUB_ENV"
echo "Version: $VERSION, build $GITHUB_RUN_NUMBER"
