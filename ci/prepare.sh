#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
project="$PWD/build/ios"
rust="$PWD/build/rust"
thumb="$PWD/build/thumb"
mkdir -p build/headers
checkout() {
 local name=$1 sha=$2 dst=$3
 if [ ! -e "$dst" ]; then
   git init -q "$dst"
   git -C "$dst" fetch --no-tags --depth=1 --filter=blob:none "https://github.com/$name.git" "$sha"
   git -C "$dst" remote add source "https://github.com/$name.git"
   git -C "$dst" config remote.source.promisor true
   git -C "$dst" config remote.source.partialclonefilter blob:none
   git -C "$dst" sparse-checkout init --no-cone
   if [[ "$name" == dkaraush/* ]]; then
     printf '%s\n' '/Cargo.toml' '/src/' '/include/' '/models/en-ru-uk.tzf.gz' '/models/silero_vad.onnx.gz' | git -C "$dst" sparse-checkout set --no-cone --stdin
   else
     printf '%s\n' '/ios/' '/LICENSE' '/NOTICE' '/THIRD_PARTY_NOTICES.md' | git -C "$dst" sparse-checkout set --no-cone --stdin
   fi
   git -C "$dst" checkout -q --detach "$sha"
 fi
 test "$(git -C "$dst" rev-parse HEAD)" = "$sha"
 git -C "$dst" diff --quiet HEAD
}
checkout kabrapratik28/ThumbFree ae0468c0ab4b73ffa24c3aa80a965718f63ecdfc "$thumb"
checkout dkaraush/tinyasr c2e03f26442ab2e4b9e14c3919a85eede2f86d84 "$rust"
bash ci/assemble.sh "$thumb" "$rust"
