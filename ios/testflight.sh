#!/bin/sh
# Archive the app and upload it to App Store Connect for TestFlight.
# Run by GitHub Actions (.github/workflows/testflight.yml), which sets
# ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH from the repository secrets.
# App Store Connect assigns the next build number during upload.
#
# The archive is signed ad hoc. The export then signs it with a distribution
# certificate and profile from signing-assets.mjs.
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

# Put a new distribution certificate in a temporary keychain and install the profile.
install_signing_assets() {
  assets=$(mktemp -d "$WORK/signing.XXXXXX")
  node signing-assets.mjs "$assets"
  keychain="$assets/signing.keychain-db"
  password=$(uuidgen)
  # Apple's own openssl writes a .p12 that the keychain can read.
  /usr/bin/openssl x509 -inform DER -in "$assets/signing.cer" -out "$assets/signing.pem"
  /usr/bin/openssl pkcs12 -export -inkey "$assets/signing.key" -in "$assets/signing.pem" \
    -out "$assets/signing.p12" -passout "pass:$password"
  security create-keychain -p "$password" "$keychain"
  security set-keychain-settings -lut 3600 "$keychain"
  security unlock-keychain -p "$password" "$keychain"
  security import "$assets/signing.p12" -k "$keychain" -P "$password" -T /usr/bin/codesign
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" > /dev/null
  security list-keychains -d user -s "$keychain" login.keychain-db
  rm -f "$assets"/signing.key "$assets"/signing.p12
  profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
  mkdir -p "$profiles"
  cp "$assets/signing.mobileprovision" "$profiles/$(cat "$assets/profile-uuid").mobileprovision"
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

# xcodebuild only prints a summary when an export fails. Show the reason from its
# own logs, without tokens, email addresses or encoded certificates and profiles,
# because the workflow logs are public.
show_export_logs() {
  find "$WORK" -path '*.xcdistributionlogs/*' -name '*.log' 2>/dev/null | while read -r log; do
    echo "--- $(basename "$log")"
    grep -iE 'error|fail|denied|forbidden|unauthori|permission|agreement|status|detail' "$log" |
      sed -E -e 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<email>/g' \
        -e 's/eyJ[A-Za-z0-9._-]+/<token>/g' \
        -e 's/([Aa]uthorization|[Cc]ookie|[Tt]oken|[Ss]ession-[Ii][Dd]|scnt)("?[ ]*[:=]).*/\1\2 <hidden>/' \
        -e 's/[A-Za-z0-9+\/=_-]{60,}/<data>/g' |
      cut -c1-500 | tail -n 60
  done
}

rm -rf "$ARCHIVE" "$EXPORT" "$WORK"/*.xcdistributionlogs
xcodebuild archive -project JigsawPuzzle.xcodeproj -scheme JigsawPuzzle \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" CODE_SIGNING_ALLOWED=NO
# The export takes the entitlements from this signature.
APP="$ARCHIVE/Products/Applications/JigsawPuzzle.app"
codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"
check_entitlements "$APP"
if [ -n "$ARCHIVE_ONLY" ]; then exit 0; fi
trap '[ $? = 0 ] || show_export_logs' EXIT

install_signing_assets

# Export a local copy first, to check the final signature before uploading.
cp ExportOptions.plist "$WORK/ExportOptions-local.plist"
plutil -replace destination -string export "$WORK/ExportOptions-local.plist"
plutil -replace manageAppVersionAndBuildNumber -bool NO "$WORK/ExportOptions-local.plist"
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$WORK/ExportOptions-local.plist" -exportPath "$EXPORT"
unzip -q "$EXPORT"/*.ipa -d "$EXPORT/ipa"
check_entitlements "$EXPORT/ipa/Payload/JigsawPuzzle.app"
rm -rf "$EXPORT"

# The API key is only used for the build number and the upload here.
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist ExportOptions.plist -exportPath "$EXPORT" \
  -authenticationKeyPath "$ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
