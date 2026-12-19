#!/bin/sh
# Archive the app and upload it to App Store Connect for TestFlight.
# App Store Connect assigns the next build number during upload.
set -e
cd "$(dirname "$0")"
ARCHIVE="${TMPDIR:-/tmp}/JigsawPuzzle.xcarchive"
rm -rf "$ARCHIVE"
xcodebuild archive -project JigsawPuzzle.xcodeproj -scheme JigsawPuzzle \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist ExportOptions.plist -exportPath "${TMPDIR:-/tmp}/JigsawPuzzle-export" \
  -allowProvisioningUpdates
