#!/bin/bash
#
# Builds the iOS app and uploads it to TestFlight.
#
# Separate from build-and-notarize.sh on purpose. The two share a target but
# nothing else: the Mac ships a notarized, Developer ID signed DMG from a
# GitHub release and updates itself through Sparkle, while iOS ships an
# App Store signed IPA through App Store Connect and updates itself through
# TestFlight. Trying to express both in one script would mean a flag on every
# step.
#
# ASCII only. Bash reads a Unicode character next to $VARIABLE as part of the
# variable name, and the failure looks nothing like the cause.

set -euo pipefail

# ---------------------------------------------------------------- constants

SCHEME="Bulletin (Release)"
APP_NAME="Bulletin"
BUNDLE_ID="pizza.martin.Bulletin"
TEAM_ID="CQXRBQKG85"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_DIR/build-ios"

ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"
EXPORT_DIR="$BUILD_DIR/export"
EXPORT_OPTIONS="$BUILD_DIR/ExportOptions.plist"

# ------------------------------------------------------------------ helpers

error() {
    echo "" >&2
    echo "ERROR: $1" >&2
    exit 1
}

step() {
    echo ""
    echo "==> $1"
}

show_log_on_failure() {
    local log="$1"
    if [ -f "$log" ]; then
        echo "--- last 30 lines of $(basename "$log") ---" >&2
        tail -30 "$log" >&2
    fi
}

usage() {
    cat <<USAGE
Usage: $(basename "$0") [BUILD_NUMBER]

Builds the iOS app and uploads it to TestFlight.

  BUILD_NUMBER  Optional. Defaults to a UTC timestamp (YYYYMMDD.HHMM), which
                always increases and is always a legal CFBundleVersion.

Credentials come from an App Store Connect API key, read from the environment:

  ASC_KEY_ID       the key's ID, the XXXXXXXXXX in AuthKey_XXXXXXXXXX.p8
  ASC_ISSUER_ID    the issuer UUID, shown above the key list
  ASC_KEY_PATH     path to the .p8 file

Create a key at
  https://appstoreconnect.apple.com/access/integrations/api
with the "App Manager" role. The .p8 downloads once and cannot be downloaded
again, so keep it somewhere safe and outside this repository.

  --validate    Build and validate the upload without actually submitting it.
USAGE
}

# -------------------------------------------------------------------- setup

VALIDATE_ONLY=false
BUILD_NUMBER=""

for argument in "$@"; do
    case "$argument" in
        -h|--help) usage; exit 0 ;;
        --validate) VALIDATE_ONLY=true ;;
        -*) error "Unknown option: $argument" ;;
        *) BUILD_NUMBER="$argument" ;;
    esac
done

if [ -z "$BUILD_NUMBER" ]; then
    BUILD_NUMBER="$(date -u +%Y%m%d.%H%M)"
fi

step "Preparing"

command -v xcrun >/dev/null || error "Xcode command line tools are required."

for variable in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_PATH; do
    if [ -z "${!variable:-}" ]; then
        error "$variable is not set. Run '$(basename "$0") --help' for how to get one."
    fi
done

[ -f "$ASC_KEY_PATH" ] || error "No API key at $ASC_KEY_PATH"

MARKETING_VERSION="$(
    xcodebuild -project "$PROJECT_DIR/$APP_NAME.xcodeproj" \
        -scheme "$SCHEME" -destination 'generic/platform=iOS' -showBuildSettings 2>/dev/null \
        | awk -F' = ' '/ MARKETING_VERSION =/ { print $2; exit }'
)"
[ -n "$MARKETING_VERSION" ] || error "Could not read MARKETING_VERSION from the project."

echo "Uploading $APP_NAME $MARKETING_VERSION ($BUILD_NUMBER)"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# --------------------------------------------------------------- archiving

step "Archiving for iOS"

# The destination is not optional. This target supports macOS as well, and
# without one xcodebuild archives the first supported platform, silently
# producing an app for the wrong operating system.
xcodebuild archive \
    -project "$PROJECT_DIR/$APP_NAME.xcodeproj" \
    -scheme "$SCHEME" \
    -archivePath "$ARCHIVE_PATH" \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -allowProvisioningUpdates \
    CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
    2>&1 | tee "$BUILD_DIR/archive.log" | tail -5

if [ ! -d "$ARCHIVE_PATH" ]; then
    show_log_on_failure "$BUILD_DIR/archive.log"
    error "The archive was not produced."
fi

# Guards against the failure this script exists to make impossible: shipping a
# Mac binary to TestFlight because the destination was wrong.
ARCHIVE_APP="$ARCHIVE_PATH/Products/Applications/$APP_NAME.app"
if ! vtool -show-build "$ARCHIVE_APP/$APP_NAME" 2>/dev/null | grep -q "platform IOS"; then
    error "The archive is not an iOS build. Check the -destination above."
fi

# ---------------------------------------------------------------- exporting

step "Exporting"

# Written here rather than checked in because it carries the build's own
# choices, and because an upload destination in a file that also serves local
# exports is a foot-gun.
cat > "$EXPORT_OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store-connect</string>
    <key>teamID</key>
    <string>$TEAM_ID</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>destination</key>
    <string>export</string>
    <key>uploadSymbols</key>
    <true/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportPath "$EXPORT_DIR" \
    -exportOptionsPlist "$EXPORT_OPTIONS" \
    -allowProvisioningUpdates \
    -authenticationKeyPath "$ASC_KEY_PATH" \
    -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
    2>&1 | tee "$BUILD_DIR/export.log" | tail -5

IPA_PATH="$(find "$EXPORT_DIR" -name '*.ipa' -maxdepth 1 | head -1)"
if [ -z "$IPA_PATH" ]; then
    show_log_on_failure "$BUILD_DIR/export.log"
    error "No IPA was produced."
fi

echo "Built $(basename "$IPA_PATH")"

# ---------------------------------------------------------------- validating

step "Validating"

# Catches the things App Store Connect would otherwise reject an hour later:
# a missing icon, a bad entitlement, a build number already used.
xcrun altool --validate-app \
    --type ios \
    --file "$IPA_PATH" \
    --apiKey "$ASC_KEY_ID" \
    --apiIssuer "$ASC_ISSUER_ID" \
    2>&1 | tee "$BUILD_DIR/validate.log" | tail -5

if grep -qi "error" "$BUILD_DIR/validate.log"; then
    show_log_on_failure "$BUILD_DIR/validate.log"
    error "Validation failed. Nothing was uploaded."
fi

if [ "$VALIDATE_ONLY" = true ]; then
    step "Done"
    echo "Validated but not uploaded: $IPA_PATH"
    exit 0
fi

# ----------------------------------------------------------------- uploading

step "Uploading to TestFlight"

xcrun altool --upload-app \
    --type ios \
    --file "$IPA_PATH" \
    --apiKey "$ASC_KEY_ID" \
    --apiIssuer "$ASC_ISSUER_ID" \
    2>&1 | tee "$BUILD_DIR/upload.log" | tail -5

if grep -qi "error" "$BUILD_DIR/upload.log"; then
    show_log_on_failure "$BUILD_DIR/upload.log"
    error "The upload failed."
fi

step "Done"
echo "Uploaded $APP_NAME $MARKETING_VERSION ($BUILD_NUMBER) to TestFlight."
echo ""
echo "Processing takes a few minutes. It will appear at"
echo "  https://appstoreconnect.apple.com/apps -> $APP_NAME -> TestFlight"
echo ""
echo "The first build of a version needs export compliance answered before it"
echo "can go to testers. Bulletin uses only HTTPS, which is exempt."
