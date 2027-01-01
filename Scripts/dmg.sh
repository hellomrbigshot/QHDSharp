#!/bin/bash
# Build an ad hoc public image or an explicitly requested Developer ID image.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-}
case "$mode" in
    adhoc) suffix="-adhoc" ;;
    notarized)
        suffix=""
        : "${SIGN_IDENTITY:?Set SIGN_IDENTITY to an installed Developer ID Application identity}"
        : "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a notarytool keychain profile name}"
        ;;
    *) echo "Usage: $0 adhoc|notarized" >&2; exit 2 ;;
esac

source_app=build/QHDSharp.app
version=$(plutil -extract CFBundleShortVersionString raw -o - "$source_app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
name="QHDSharp-$version-macOS-arm64$suffix.dmg"
mkdir -p build/dist
work=$(mktemp -d "$PWD/build/disk.XXXXXX")
mount="$work/mounted"
mounted=0
cleanup() {
    if [[ "$mounted" == 1 ]]; then
        hdiutil detach -quiet "$mount" || { echo "Eject $mount manually" >&2; return 1; }
    fi
    rm -rf "$work"
}
trap cleanup EXIT
mkdir "$work/image" "$mount"
app="$work/image/QHDSharp.app"
image="$work/$name"
ditto --noextattr --noqtn "$source_app" "$app"
ln -s /Applications "$work/image/Applications"
cp "$app/Contents/Resources/QHDSharp.icns" "$work/image/.VolumeIcon.icns"
xcrun SetFile -a C "$work/image"

notarize() {
    local input="$1" ticket="$2" result="$work/$3.plist"
    xcrun notarytool submit "$input" --keychain-profile "$NOTARY_PROFILE" --wait \
        --no-progress --output-format plist > "$result"
    if [[ "$(plutil -extract status raw -o - "$result")" != Accepted ]]; then
        echo "Apple did not accept submission $(plutil -extract id raw -o - "$result")." >&2
        exit 1
    fi
    xcrun stapler staple "$ticket"
    xcrun stapler validate "$ticket"
}

if [[ "$mode" == notarized ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
    codesign -dv --verbose=4 "$app" 2>&1 | grep '^Authority=Developer ID Application:'
    codesign --verify --strict "$app"
    syspolicy_check notary-submission "$app"
    # Staple the app separately so it carries its ticket after being copied.
    ditto -c -k --keepParent "$app" "$work/app.zip"
    notarize "$work/app.zip" "$app" application
else
    codesign --force --options runtime --timestamp=none --sign - "$app"
    codesign -dv --verbose=4 "$app" 2>&1 | grep '^Signature=adhoc'
    echo "Ad hoc app signature only. No Developer ID or Apple notarization."
fi
codesign --verify --strict "$app"
hdiutil create -quiet -fs HFS+ -format UDZO -volname "QHDSharp" -noanyowners \
    -srcfolder "$work/image" "$image"

if [[ "$mode" == notarized ]]; then
    codesign --timestamp --sign "$SIGN_IDENTITY" --identifier org.qhdsharp.app.dmg "$image"
    notarize "$image" "$image" disk
    codesign --verify --strict "$image"
    spctl --assess --type open --context context:primary-signature --verbose=2 "$image"
fi

# Check the packaged copy and the drag target, independent of Finder.
hdiutil verify -quiet "$image"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mount" "$image"
mounted=1
[[ "$(readlink "$mount/Applications")" == /Applications ]]
codesign --verify --strict "$mount/QHDSharp.app"
cmp "$mount/QHDSharp.app/Contents/MacOS/QHDSharp" "$app/Contents/MacOS/QHDSharp"
cmp "$mount/QHDSharp.app/Contents/Resources/LICENSE" LICENSE
if [[ "$mode" == notarized ]]; then
    xcrun stapler validate "$mount/QHDSharp.app"
    syspolicy_check distribution "$mount/QHDSharp.app"
fi
hdiutil detach -quiet "$mount"
mounted=0
(cd "$work" && shasum -a 256 "$name" > "$name.sha256")
mv "$image" "$image.sha256" build/dist/
echo "Verified build/dist/$name"
