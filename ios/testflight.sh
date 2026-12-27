#!/bin/sh
# Archive the app and upload it to App Store Connect for TestFlight.
# App Store Connect assigns the next build number during upload.
# Signs in with an App Store Connect API key (Admin role), so no Apple ID is
# needed in Xcode. Override with ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH.
set -e
cd "$(dirname "$0")"
: "${ASC_KEY_ID:=HX3DH8GP6X}"
: "${ASC_KEY_PATH:=$HOME/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8}"
: "${ASC_ISSUER_ID:=febb9004-c735-4233-874c-44ed29ab7c7d}"
AUTH="-authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER_ID"
ARCHIVE="${TMPDIR:-/tmp}/JigsawPuzzle.xcarchive"
rm -rf "$ARCHIVE"
xcodebuild archive -project JigsawPuzzle.xcodeproj -scheme JigsawPuzzle \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -allowProvisioningUpdates $AUTH
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist ExportOptions.plist -exportPath "${TMPDIR:-/tmp}/JigsawPuzzle-export" \
  -allowProvisioningUpdates $AUTH
