#!/bin/zsh
# Regenerates the app icons from their SVG sources: Resources/AppIcon.icns (release, black) and
# Resources/AppIcon-dev.icns (development build, orange, from Resources/Icons/AppIcon-dev.svg). Run it
# after changing an SVG and commit the result: the build copies the .icns and never renders anything.
#
#   scripts/make-app-icon.sh
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

swiftc -O "$repo_root/scripts/render-svg.swift" -o "$work/render-svg"

# Renders one SVG into an .icns: the iconset needs each size at 1x and 2x, as its names say.
# $1 is the source SVG, $2 the output .icns name in Resources/.
build_icns() {
    local source_svg="$repo_root/Resources/Icons/$1"
    local output_name="$2"
    local iconset="$work/${output_name%.icns}.iconset"
    mkdir "$iconset"

    # name:pixels, as the iconset format requires.
    for entry in icon_16x16:16 icon_16x16@2x:32 icon_32x32:32 icon_32x32@2x:64 \
                 icon_128x128:128 icon_128x128@2x:256 icon_256x256:256 icon_256x256@2x:512 \
                 icon_512x512:512 icon_512x512@2x:1024; do
        "$work/render-svg" "$source_svg" "$iconset/${entry%%:*}.png" "${entry##*:}"
    done

    iconutil --convert icns --output "$repo_root/Resources/$output_name" "$iconset"
    print "Created: $repo_root/Resources/$output_name"
}

build_icns AppIcon.svg AppIcon.icns
build_icns AppIcon-dev.svg AppIcon-dev.icns
