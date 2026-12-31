#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../build/ios"
archive="$PWD/../VoiceType.xcarchive"
number="$((100 + GITHUB_RUN_NUMBER)).$GITHUB_RUN_ATTEMPT"
xcodebuild -project ThumbFree.xcodeproj -scheme ThumbFree -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$archive" \
  CODE_SIGN_IDENTITY=- AD_HOC_CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic \
  ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon CURRENT_PROJECT_VERSION="$number" archive
app="$archive/Products/Applications/ThumbFree.app"
test -s "$app/en-ru-uk.tzf"
test -s "$app/silero_vad.onnx"
test -s "$app/Assets.car"
base=io.github.maxryabov.voicetype
verify() {
  local path="$1" suffix="$2"
  test "$(plutil -extract CFBundleIdentifier raw "$path/Info.plist")" = "$base$suffix"
  test "$(plutil -extract CFBundleVersion raw "$path/Info.plist")" = "$number"
  codesign --verify "$path"
  if [[ "$suffix" != .widgets ]]; then
    codesign -d --entitlements :- "$path" > ../signed.plist
    test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.application-groups:0' ../signed.plist)" = "group.$base"
  fi
}
verify "$app" ""
verify "$app/PlugIns/ThumbFreeKeyboard.appex" .keyboard
verify "$app/PlugIns/ThumbFreeWidgets.appex" .widgets
ditto -c -k --keepParent "$archive" ../VoiceType.zip
