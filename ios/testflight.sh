#!/bin/sh
# Archive the app and upload it to App Store Connect for TestFlight.
# Run by GitHub Actions (.github/workflows/testflight.yml), which sets
# ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH from the repository secrets.
# App Store Connect assigns the next build number during upload.
#
# The archive is signed ad hoc, and only the export uses Apple's cloud-managed
# distribution certificate. Otherwise every fresh runner would register another
# development certificate.
#
# ARCHIVE_ONLY=1 stops before anything that needs the API key.
set -e
cd "$(dirname "$0")"
if [ -z "$ARCHIVE_ONLY" ]; then
  : "${ASC_KEY_ID:?is not set}" "${ASC_ISSUER_ID:?is not set}" "${ASC_KEY_PATH:?is not set}"
fi
WORK="${TMPDIR:-/tmp}"
ARCHIVE="$WORK/JigsawPuzzle.xcarchive"
EXPORT="$WORK/JigsawPuzzle-export"
ENTITLEMENTS=JigsawPuzzle.entitlements

# Run xcodebuild signed in with the API key.
xcodebuild_auth() {
  xcodebuild "$@" -allowProvisioningUpdates -authenticationKeyPath "$ASC_KEY_PATH" \
    -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"
}

# Fail unless the app at $1 is signed with every entitlement the project lists.
# Without them the app still uploads, but Game Center and iCloud saves break.
check_entitlements() {
  codesign -d --entitlements - --xml "$1" > "$WORK/signed-entitlements.plist"
  for key in $(plutil -convert xml1 -o - "$ENTITLEMENTS" | sed -n 's/.*<key>\(.*\)<\/key>.*/\1/p'); do
    if ! grep -qF "<key>$key</key>" "$WORK/signed-entitlements.plist"; then
      echo "error: $1 is missing the $key entitlement" >&2
      exit 1
    fi
  done
  echo "Entitlements OK: $1"
}

rm -rf "$ARCHIVE" "$EXPORT"
xcodebuild archive -project JigsawPuzzle.xcodeproj -scheme JigsawPuzzle \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" CODE_SIGNING_ALLOWED=NO
# The export takes the entitlements from this signature.
APP="$ARCHIVE/Products/Applications/JigsawPuzzle.app"
codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"
check_entitlements "$APP"
if [ -n "$ARCHIVE_ONLY" ]; then exit 0; fi

# Export a local copy first, to check the final signature before uploading.
cp ExportOptions.plist "$WORK/ExportOptions-local.plist"
plutil -replace destination -string export "$WORK/ExportOptions-local.plist"
xcodebuild_auth -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$WORK/ExportOptions-local.plist" -exportPath "$EXPORT"
unzip -q "$EXPORT"/*.ipa -d "$EXPORT/ipa"
check_entitlements "$EXPORT/ipa/Payload/JigsawPuzzle.app"
rm -rf "$EXPORT"

xcodebuild_auth -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist ExportOptions.plist -exportPath "$EXPORT"
