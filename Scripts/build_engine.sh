#!/bin/bash
# Build the static FreeDO engine (libfreedo + libcue) XCFramework for the four shipping Apple
# destinations, from the same target the app compiles in source mode.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
name=FreeDOEngine
out=${1:-"$root/build/engine"}
mkdir -p "$out"
out=$(cd "$out" && pwd)
stage=$(mktemp -d "$out/stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
export PV_4DO_BUILD_ENGINE=1
args=()
for platform in iphoneos iphonesimulator appletvos appletvsimulator; do
    case "$platform" in
        iphoneos) triple=arm64-apple-ios17.0 ;;
        iphonesimulator) triple=arm64-apple-ios17.0-simulator ;;
        appletvos) triple=arm64-apple-tvos17.0 ;;
        appletvsimulator) triple=arm64-apple-tvos17.0-simulator ;;
    esac
    opts=(--build-system native --package-path "$root" --product "$name" --configuration release
          --scratch-path "$out/$platform" --triple "$triple" --sdk "$(xcrun --sdk "$platform" --show-sdk-path)")
    xcrun swift build "${opts[@]}" -j "${JOBS:-4}"
    bin=$(xcrun swift build "${opts[@]}" --show-bin-path)
    mkdir "$stage/$platform"
    xcrun strip -S -o "$stage/$platform/lib$name.a" "$bin/lib$name.a"
    args+=(-library "$stage/$platform/lib$name.a")
done
xcodebuild -create-xcframework "${args[@]}" -output "$stage/$name.xcframework"
rm -rf "$out/$name.xcframework" "$out/$name.xcframework.zip"
cp -R "$stage/$name.xcframework" "$out/"
ditto -c -k --keepParent "$stage/$name.xcframework" "$out/$name.xcframework.zip"
swift package compute-checksum "$out/$name.xcframework.zip"
