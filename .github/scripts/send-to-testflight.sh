#!/bin/bash
# Signs an unsigned Xcode archive and uploads it to TestFlight.
# Usage: send-to-testflight.sh Runner.xcarchive.tar.gz
# Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 and APPLE_TEAM_ID from the environment.
set -eu
ARCHIVE="$1"

MISSING=
for NAME in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
  if [ -z "${!NAME:-}" ]; then MISSING="$MISSING $NAME"; fi
done
if [ "$MISSING" = " ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID" ]; then
  echo "::notice::No App Store Connect key: nothing sent to TestFlight."
  exit 0
elif [ -n "$MISSING" ]; then
  echo "::error::Missing secrets:$MISSING"
  exit 1
fi

umask 077
WORK="$(mktemp -d "${RUNNER_TEMP:-/tmp}/testflight.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
printf '%s\n' "$ASC_KEY_P8" > "$WORK/key.p8"
tar -xzf "$ARCHIVE" -C "$WORK"

OPTIONS="$WORK/options.plist"
plutil -create xml1 "$OPTIONS"
plutil -insert method -string app-store-connect "$OPTIONS"
plutil -insert destination -string upload "$OPTIONS"
plutil -insert signingStyle -string automatic "$OPTIONS"
plutil -insert teamID -string "$APPLE_TEAM_ID" "$OPTIONS"

# Xcode picks the next free build number itself, so running a tag again is fine.
xcodebuild -exportArchive \
  -archivePath "$WORK/Runner.xcarchive" \
  -exportPath "$WORK/export" \
  -exportOptionsPlist "$OPTIONS" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$WORK/key.p8" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
echo "::notice::Build sent to App Store Connect. TestFlight offers it once Apple has processed it."
