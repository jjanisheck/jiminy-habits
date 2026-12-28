#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
assets=../Jiminy/Assets.xcassets
out=../DerivedData/Web
mkdir -p "$out"
xcrun swiftc Export.swift ../Jiminy/MonthArt.swift -o "$out/draw"
"$out/draw" "$out"
for scene in "$out"/*-{narrow,wide}.png; do
    cwebp -quiet -q 85 "$scene" -o "${scene%.png}.webp"
done
cwebp -quiet -q 96 "$assets/Brand.imageset/Brand.png" -o "$out/launch.webp"
node bundle.mjs
