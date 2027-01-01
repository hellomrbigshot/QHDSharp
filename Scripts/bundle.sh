#!/bin/sh
# Assemble a fresh bundle so links or old files inside build/ never get signed.
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD/build/edge.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="HiDPI Edge.app"
contents="$stage/$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
cp build/HiDPIEdge "$contents/MacOS/"
cp Resources/Info.plist "$contents/"
cp -R Resources/*.lproj "$contents/Resources/"
(
    cd "$stage"
    xcrun swift ../../Scripts/Icon.swift
    iconutil -c icns Edge.iconset -o "$contents/Resources/Edge.icns"
)
codesign --force --sign - --timestamp=none "$stage/$app"
codesign --verify --strict "$stage/$app"
if [ -e "build/$app" ] || [ -L "build/$app" ]; then
    mv "build/$app" "$stage/previous.app"
fi
mv "$stage/$app" build/
printf 'Built build/%s\n' "$app"
