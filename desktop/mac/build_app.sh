#!/bin/bash
# Builds dist/FL Phone Sync.app (run from the desktop folder on a Mac): mac/build_app.sh [version]
# Used by both GitHub workflows, so every test run builds exactly what a release ships.
set -euo pipefail
VERSION="${1:-0.0.0}"
APP="dist/FL Phone Sync.app"

pyinstaller --noconfirm --windowed --name "FL Phone Sync" --osx-bundle-identifier com.flphonesync.app \
  --icon ../webapp/icons/icon-512.png --collect-all imageio_ffmpeg flsync.py

PLIST="$APP/Contents/Info.plist"
pb() { /usr/libexec/PlistBuddy -c "$1" "$PLIST"; }
pb "Set :CFBundleShortVersionString $VERSION"
pb "Add :CFBundleVersion string $VERSION" 2>/dev/null || pb "Set :CFBundleVersion $VERSION"
pb "Add :NSDocumentsFolderUsageDescription string 'FL Phone Sync watches your FL Studio projects for saves and sends new versions to your phone.'"
pb "Add :NSDesktopFolderUsageDescription string 'FL Phone Sync watches the FL Studio project folders you choose.'"
pb "Add :NSDownloadsFolderUsageDescription string 'FL Phone Sync watches the FL Studio project folders you choose.'"

# Editing Info.plist breaks PyInstaller's ad-hoc signature, and Apple Silicon refuses to start
# unsigned code, so sign it again (ad-hoc). The release workflow re-signs with a Developer ID
# certificate when one is configured.
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
echo "Built $APP ($VERSION, $(uname -m))"
