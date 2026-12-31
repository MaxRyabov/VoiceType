#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export HOMEBREW_NO_AUTO_UPDATE=1
command -v xcodegen || brew install xcodegen
xcodebuild -version
bash ci/prepare.sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
for target in aarch64-apple-ios aarch64-apple-ios-sim; do
 (cd build/rust && cargo build --offline --lib --release --features c-api --target "$target" --target-dir ../targets)
done
xcodebuild -create-xcframework \
 -library build/targets/aarch64-apple-ios/release/libtinyasr.a -headers build/headers \
 -library build/targets/aarch64-apple-ios-sim/release/libtinyasr.a -headers build/headers \
 -output build/ios/CTinyASR.xcframework
root=$PWD
mkdir -p artifacts
cd build/ios
xcodegen generate
args=(-project ThumbFree.xcodeproj -scheme ThumbFree -derivedDataPath "$root/build/dd" -parallel-testing-enabled NO)
xcodebuild "${args[@]}" -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
app="$root/build/dd/Build/Products/Release-iphoneos/ThumbFree.app"
test -s "$app/en-ru-uk.tzf"
test -s "$app/silero_vad.onnx"
test -d "$app/PlugIns/ThumbFreeKeyboard.appex"
test -d "$app/PlugIns/ThumbFreeWidgets.appex"
ditto -c -k --keepParent "$app" "$root/artifacts/VoiceType-0.2-unsigned-device.zip"
id=$(xcrun simctl list devices available -j | python3 -c 'import json,sys
all=[d for k,v in json.load(sys.stdin)["devices"].items() if "iOS-" in k and int(k.split("iOS-")[1].split("-")[0])>=26 for d in v if d["name"].startswith("iPhone")]
print(next((d for d in all if d["name"]=="iPhone 17 Pro"),all[0])["udid"])')
xcodebuild "${args[@]}" -configuration Debug -destination "id=$id" -only-testing:ThumbFreeTests/VoiceTests -resultBundlePath "$root/build/Voice.xcresult" test
ditto -c -k --keepParent "$root/build/dd/Build/Products/Debug-iphonesimulator/ThumbFree.app" "$root/artifacts/VoiceType-0.2-simulator.zip"
