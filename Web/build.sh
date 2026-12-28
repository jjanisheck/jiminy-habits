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
cwebp -quiet -q 86 "$assets/Parchment.imageset/Parchment.png" -o "$out/paper.webp"
cwebp -quiet -q 96 -resize 240 240 "$assets/Brand.imageset/Brand.png" -o "$out/brand.webp"
cwebp -quiet -q 92 -resize 640 640 "$assets/LaunchLogo.imageset/LaunchLogo.png" -o "$out/launch.webp"
node bundle.mjs
