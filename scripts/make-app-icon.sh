#!/bin/zsh
# Regenerates Resources/AppIcon.icns from Resources/Icons/AppIcon.svg. Run it after changing the
# SVG and commit the result: the build copies the .icns and never renders anything.
#
#   scripts/make-app-icon.sh
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
source_svg="$repo_root/Resources/Icons/AppIcon.svg"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

iconset="$work/AppIcon.iconset"
mkdir "$iconset"
swiftc -O "$repo_root/scripts/render-svg.swift" -o "$work/render-svg"

# name:pixels, as the iconset format requires.
for entry in icon_16x16:16 icon_16x16@2x:32 icon_32x32:32 icon_32x32@2x:64 \
             icon_128x128:128 icon_128x128@2x:256 icon_256x256:256 icon_256x256@2x:512 \
             icon_512x512:512 icon_512x512@2x:1024; do
    "$work/render-svg" "$source_svg" "$iconset/${entry%%:*}.png" "${entry##*:}"
done

iconutil --convert icns --output "$repo_root/Resources/AppIcon.icns" "$iconset"
print "Created: $repo_root/Resources/AppIcon.icns"
