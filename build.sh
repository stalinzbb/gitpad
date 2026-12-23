#!/bin/bash
# Build GitPad.app from the SwiftPM executable.
set -euo pipefail
cd "$(dirname "$0")"
# app icon: regenerate only when the generator is newer than the shipped icns
if [ ! -f Resources/AppIcon.icns ] || [ make-icon.swift -nt Resources/AppIcon.icns ] \
   || [ Resources/AppIcon-source.png -nt Resources/AppIcon.icns ]; then
    ./make-icns.sh
fi
# Xcode 27's default SwiftPM build system stamps the binary with the deployment target as its
# SDK, and macOS then draws every control in a legacy style. Stamp the real SDK instead.
SDK=$(xcrun --sdk macosx --show-sdk-version)
swift build -c release -Xlinker -platform_version -Xlinker macos -Xlinker 13.0 -Xlinker "$SDK"
STAMP=$(xcrun vtool -show-build .build/release/GitPad | awk '$1 == "sdk" { print $2 }')
[ "$STAMP" = "$SDK" ] || { echo "binary is stamped SDK '$STAMP', expected $SDK — controls would render in a legacy style"; exit 1; }
rm -rf GitPad.app
mkdir -p GitPad.app/Contents/MacOS GitPad.app/Contents/Resources
cp .build/release/GitPad GitPad.app/Contents/MacOS/
cp Info.plist GitPad.app/Contents/
cp Resources/AppIcon.icns Resources/MenuBarIcon.svg GitPad.app/Contents/Resources/
codesign --force --options runtime --sign - GitPad.app
echo "Built $(pwd)/GitPad.app"
