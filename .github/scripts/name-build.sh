#!/bin/bash
# Gives the build its version, for the steps that follow: the tag without its "v" on a release
# (v1.2.0 -> 1.2.0, also written into the app), "dev" otherwise.
set -eu
VERSION=dev
BUILD_FLAGS=
if [ "${GITHUB_REF_TYPE:-}" = tag ]; then
  VERSION="${GITHUB_REF_NAME#v}"
  BUILD_FLAGS="--build-name=$VERSION --build-number=$GITHUB_RUN_NUMBER"
fi
{
  echo "VERSION=$VERSION"
  echo "BUILD_FLAGS=$BUILD_FLAGS"
} >> "$GITHUB_ENV"
echo "Version: $VERSION"
