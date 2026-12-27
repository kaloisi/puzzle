#!/bin/sh
# Archive the app and upload it to App Store Connect for TestFlight.
# App Store Connect assigns the next build number during upload.
# Signs in with an App Store Connect API key (Admin role), so no Apple ID is
# needed in Xcode. Override with ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH.
#
# With CI=true (set by GitHub Actions) the archive is signed ad hoc, and only
# the export uses Apple's cloud-managed distribution certificate. Otherwise
# every fresh runner would register another development certificate.
#
# ARCHIVE_ONLY=1 stops before anything that needs the API key.
set -e
cd "$(dirname "$0")"
: "${ASC_KEY_ID:=HX3DH8GP6X}"
: "${ASC_KEY_PATH:=$HOME/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8}"
: "${ASC_ISSUER_ID:=febb9004-c735-4233-874c-44ed29ab7c7d}"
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
set -- archive -project JigsawPuzzle.xcodeproj -scheme JigsawPuzzle \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE"
if [ "$CI" = true ]; then
  xcodebuild "$@" CODE_SIGNING_ALLOWED=NO
  # The export takes the entitlements from this signature.
  APP="$ARCHIVE/Products/Applications/JigsawPuzzle.app"
  codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"
  check_entitlements "$APP"
else
  xcodebuild_auth "$@"
fi
if [ -n "$ARCHIVE_ONLY" ]; then exit 0; fi

if [ "$CI" = true ]; then
  # Export a local copy first, to check the final signature before uploading.
  cp ExportOptions.plist "$WORK/ExportOptions-local.plist"
  plutil -replace destination -string export "$WORK/ExportOptions-local.plist"
  xcodebuild_auth -exportArchive -archivePath "$ARCHIVE" \
    -exportOptionsPlist "$WORK/ExportOptions-local.plist" -exportPath "$EXPORT"
  unzip -q "$EXPORT"/*.ipa -d "$EXPORT/ipa"
  check_entitlements "$EXPORT/ipa/Payload/JigsawPuzzle.app"
  rm -rf "$EXPORT"
fi

xcodebuild_auth -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist ExportOptions.plist -exportPath "$EXPORT"
