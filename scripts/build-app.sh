#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
configuration="${1:-debug}"

if [[ "$configuration" != "debug" && "$configuration" != "release" ]]; then
    print -u2 "Uso: $0 [debug|release]"
    exit 2
fi

swift build --configuration "$configuration" --product Agentic
swift build --configuration "$configuration" --product agentic-task
binary_directory="$(swift build --configuration "$configuration" --show-bin-path)"
app_bundle="$repo_root/.build/$configuration/Agentic.app"
bundle_identifier="com.bernardopacheco.agentic"
# Ad-hoc signing by default. Set AGENTIC_CODESIGN_IDENTITY to a certificate
# name to sign with a stable identity instead.
signing_identity="${AGENTIC_CODESIGN_IDENTITY:--}"

rm -rf "$app_bundle"
mkdir -p "$app_bundle/Contents/MacOS" "$app_bundle/Contents/Resources"
cp "$binary_directory/Agentic" "$app_bundle/Contents/MacOS/Agentic"
cp "$binary_directory/agentic-task" "$app_bundle/Contents/MacOS/agentic-task"
cp "$repo_root/Resources/Agentic-Info.plist" "$app_bundle/Contents/Info.plist"
# The channel key: "dev" for a debug build, "release" for a release build. Only the exact value
# "release" is the installed app (see BuildChannel in Core). The source plist is never changed.
if [[ "$configuration" == "debug" ]]; then
    build_channel="dev"
    app_icon="AppIcon-dev.icns"
else
    build_channel="release"
    app_icon="AppIcon.icns"
fi
/usr/libexec/PlistBuddy -c "Add :AgenticBuildChannel string $build_channel" "$app_bundle/Contents/Info.plist"
cp "$repo_root/Resources/$app_icon" "$app_bundle/Contents/Resources/AppIcon.icns"
cp "$repo_root/Resources/Icons/MenuBarIcon.svg" "$app_bundle/Contents/Resources/MenuBarIcon.svg"

codesign --force --sign "$signing_identity" \
    --identifier "$bundle_identifier" \
    "$app_bundle/Contents/MacOS/Agentic"
codesign --force --sign "$signing_identity" \
    --identifier "$bundle_identifier" \
    "$app_bundle/Contents/MacOS/agentic-task"
codesign --force --sign "$signing_identity" \
    --identifier "$bundle_identifier" \
    "$app_bundle"
codesign --verify --deep --strict "$app_bundle"

print "Created: $app_bundle"
