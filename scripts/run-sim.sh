#!/bin/sh
# Builds Nadi for the iOS Simulator and launches it on a mock strap.
# usage: run-sim.sh [rest|workout|whoop4|path/to/capture.log]
set -eu

cd "$(dirname "$0")/.."

SOURCE="${1:-rest}"
BUNDLE_ID="dev.nadi.Nadi"
DERIVED_DATA="target/xcode"

DEVICE="$(xcrun simctl list devices booted | sed -n 's/.*(\([0-9A-F-]\{36\}\)) (Booted).*/\1/p' | head -1)"
if [ -z "$DEVICE" ]; then
  DEVICE="$(xcrun simctl list devices available | sed -n 's/.*iPhone.*(\([0-9A-F-]\{36\}\)).*/\1/p' | head -1)"
fi
if [ -z "$DEVICE" ]; then
  echo "No iPhone simulator is installed. Install one with: xcodebuild -downloadPlatform iOS" >&2
  exit 1
fi

xcrun simctl bootstatus "$DEVICE" -b >/dev/null
open -a Simulator 2>/dev/null || true

xcodebuild -project swift/Nadi.xcodeproj -scheme Nadi -destination "id=$DEVICE" \
  -derivedDataPath "$DERIVED_DATA" CODE_SIGNING_ALLOWED=NO PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  -quiet build

xcrun simctl install "$DEVICE" "$DERIVED_DATA/Build/Products/Debug-iphonesimulator/Nadi.app"

if [ -f "$SOURCE" ]; then
  CAPTURE="$(cd "$(dirname "$SOURCE")" && pwd)/$(basename "$SOURCE")"
  xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" -NadiMockCapture "$CAPTURE"
else
  xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" -NadiMockFeed "$SOURCE"
fi
