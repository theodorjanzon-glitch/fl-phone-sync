#!/bin/bash
# Wraps dist/FL Phone Sync.app in a disk image with an Applications shortcut next to it, so
# installing is: open the .dmg, drag the app across. Usage: mac/make_dmg.sh dist/FL-Phone-Sync-Mac.dmg
set -euo pipefail
OUT="$1"
APP="dist/FL Phone Sync.app"
STAGE="$(mktemp -d)/FL Phone Sync"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/FL Phone Sync.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$OUT"
for attempt in 1 2 3; do   # hdiutil on CI machines sometimes fails with "Resource busy"
  if hdiutil create -volname "FL Phone Sync" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$OUT"; then
    break
  fi
  [ "$attempt" = 3 ] && exit 1
  sleep 10
done
hdiutil verify "$OUT"

# prove the image really contains a working, correctly signed app
MNT="$(mktemp -d)"
hdiutil attach "$OUT" -nobrowse -readonly -mountpoint "$MNT" >/dev/null
trap 'hdiutil detach "$MNT" -force >/dev/null 2>&1 || true' EXIT
test -L "$MNT/Applications"
codesign --verify --deep --strict "$MNT/FL Phone Sync.app"
echo "Made $OUT ($(du -h "$OUT" | cut -f1))"
