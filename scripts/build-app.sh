#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
configuration="${1:-debug}"

if [[ "$configuration" != "debug" && "$configuration" != "release" && "$configuration" != "agenttest" ]]; then
    print -u2 "Uso: $0 [debug|release|agenttest]"
    exit 2
fi

if [[ "$configuration" == "agenttest" ]]; then
    swift_configuration="debug"
    app_name="AgenticAgentTest"
    bundle_identifier="com.bernardopacheco.agentic.agenttest"
else
    swift_configuration="$configuration"
    app_name="Agentic"
    bundle_identifier="com.bernardopacheco.agentic"
fi

swift build --configuration "$swift_configuration" --product Agentic
binary_directory="$(swift build --configuration "$swift_configuration" --show-bin-path)"
app_bundle="$repo_root/.build/$swift_configuration/$app_name.app"
default_identity="$(security find-identity -v -p codesigning 2>/dev/null \
    | awk -F '"' '/"Apple Development: / { print $2; exit }')"
signing_identity="${AGENTIC_CODESIGN_IDENTITY:-${default_identity:--}}"

rm -rf "$app_bundle"
mkdir -p "$app_bundle/Contents/MacOS" "$app_bundle/Contents/Resources"
cp "$binary_directory/Agentic" "$app_bundle/Contents/MacOS/$app_name"
cp "$repo_root/Resources/Agentic-Info.plist" "$app_bundle/Contents/Info.plist"
if [[ "$configuration" == "agenttest" ]]; then
    /usr/libexec/PlistBuddy \
        -c "Set :CFBundleIdentifier $bundle_identifier" \
        -c "Set :CFBundleExecutable $app_name" \
        -c "Set :CFBundleName $app_name" \
        -c "Set :CFBundleDisplayName $app_name" \
        "$app_bundle/Contents/Info.plist"
fi
case "$configuration" in
    release) build_channel="release"; app_icon="AppIcon.icns" ;;
    agenttest) build_channel="agenttest"; app_icon="AppIcon-dev.icns" ;;
    *) build_channel="dev"; app_icon="AppIcon-dev.icns" ;;
esac
/usr/libexec/PlistBuddy -c "Add :AgenticBuildChannel string $build_channel" "$app_bundle/Contents/Info.plist"
cp "$repo_root/Resources/$app_icon" "$app_bundle/Contents/Resources/AppIcon.icns"
cp "$repo_root/homelab.toml" "$app_bundle/Contents/Resources/homelab.toml"
cp "$repo_root/Resources/Icons/MenuBarIcon.svg" "$app_bundle/Contents/Resources/MenuBarIcon.svg"

codesign --force --sign "$signing_identity" \
    --identifier "$bundle_identifier" \
    "$app_bundle/Contents/MacOS/$app_name"
codesign --force --sign "$signing_identity" \
    --identifier "$bundle_identifier" \
    "$app_bundle"
codesign --verify --deep --strict "$app_bundle"

print "Created: $app_bundle"
