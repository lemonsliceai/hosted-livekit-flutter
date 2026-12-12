#!/bin/zsh -il
# Builds and runs the example on an iOS simulator. Output is also written to run.log.
cd "$(dirname "$0")"
exec > >(tee run.log) 2>&1
set -x
command -v flutter || { echo "FLUTTER_NOT_FOUND"; exit 1; }
command -v pod || echo "COCOAPODS_NOT_FOUND"
flutter --version
DEVICE=$(xcrun simctl list devices booted | grep -Eo '[0-9A-F-]{36}' | head -1)
if [ -z "$DEVICE" ]; then
  DEVICE=$(xcrun simctl list devices available | grep -E '^ +iPhone' | grep -Eo '[0-9A-F-]{36}' | tail -1)
  xcrun simctl boot "$DEVICE"
fi
open -a Simulator
echo "DEVICE=$DEVICE"
flutter pub get
(cd ios && pod install --repo-update)
flutter run -d "$DEVICE" "$@"
