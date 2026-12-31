#!/bin/bash
set -euo pipefail
thumb=$1
rust=$2
root=$PWD
dst=$PWD/build/ios
test ! -e "$dst" || { echo "Move build/ios aside before a new build"; exit 1; }
cmp native/tinyasr.h "$rust/include/tinyasr.h"
mkdir -p build/headers
cp -R "$thumb/ios" "$dst"
(cd "$dst" && GIT_CEILING_DIRECTORIES="$root/build" git apply --no-index --whitespace=error "$root/native/voice.patch")
grep -q "case tiny(TinyEngine)" "$dst/App/Session/Transcriber.swift"
grep -q "CTinyASR.xcframework" "$dst/project.yml"
mkdir -p "$dst/Notices"
cp "$thumb"/{LICENSE,NOTICE,THIRD_PARTY_NOTICES.md} *-LICENSE "$dst/Notices/"
cp native/{VoiceHome,Terms,TinyEngine}.swift "$dst/App/"
cp native/VoiceTests.swift "$dst/AppTests/"
cp native/tinyasr.h build/headers/
echo 'module CTinyASR { header "tinyasr.h" export * }' > build/headers/module.modulemap
for file in en-ru-uk.tzf silero_vad.onnx; do
 expected=$(awk -v path="runtime/$file.gz" '$2==path { print $1 }' SHA256SUMS)
 test "$(shasum -a 256 "$rust/models/$file.gz" | cut -d' ' -f1)" = "$expected"
 gzip -dc "$rust/models/$file.gz" > "$dst/$file"
done
