#!/bin/bash
# Standalone local share target for an iOS Simulator. The travel app is untouched.
set -euo pipefail
cd "$(dirname "$0")"
device=$(xcrun simctl getenv "${1:-booted}" SIMULATOR_UDID)
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
compiler=(
    xcrun --sdk iphonesimulator swiftc -sdk "$sdk"
    -target "$(uname -m)-apple-ios17.0-simulator"
    -swift-version 5 -parse-as-library
)
output="../../build/ios-share-test"
app="$output/TripShareTest.app"
extension="$app/PlugIns/SharePreview.appex"
mkdir -p "$extension"
cp App.plist "$app/Info.plist"
cp Extension.plist "$extension/Info.plist"
cp Icon*.png "$app/"
"${compiler[@]}" Preview.swift -application-extension -Xlinker -e -Xlinker _NSExtensionMain -o "$extension/SharePreview"
"${compiler[@]}" App.swift -o "$app/TripShareTest"
codesign --force --sign - --timestamp=none "$extension"
codesign --force --sign - --timestamp=none "$app"
xcrun simctl install "$device" "$app"
echo "공유 테스트 설치 완료 ($device)"
