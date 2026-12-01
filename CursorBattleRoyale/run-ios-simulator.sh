#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")"

DEVICE_ID="${1:-C6208576-E27C-4E7A-9EFC-5FB1D31A8D61}"
BUNDLE_ID="com.christopherschmidt.trashbattleroyale.ios"
APP_PATH="build/Debug-iphonesimulator/TrashBattleRoyale.app"

xcodebuild \
  -project TrashBattleRoyaleIOS.xcodeproj \
  -target "TrashBattleRoyale iOS" \
  -configuration Debug \
  -sdk iphonesimulator \
  CODE_SIGNING_ALLOWED=NO \
  build

xcrun simctl boot "$DEVICE_ID" 2>/dev/null || true
open -a Simulator
xcrun simctl install "$DEVICE_ID" "$APP_PATH"
xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID"
