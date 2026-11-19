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
cp "$repo_root/Resources/AppIcon.icns" "$app_bundle/Contents/Resources/AppIcon.icns"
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
