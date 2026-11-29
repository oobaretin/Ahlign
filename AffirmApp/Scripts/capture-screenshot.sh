#!/bin/sh
# Saves a PNG from the booted iOS Simulator.
# Usage: ./AffirmApp/Scripts/capture-screenshot.sh home
set -e
LABEL="${1:-screen}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/screenshots/export"
mkdir -p "$OUT"
STAMP="$(date +%Y%m%d-%H%M%S)"
FILE="$OUT/${STAMP}-${LABEL}.png"
if ! xcrun simctl list devices booted 2>/dev/null | grep -q Booted; then
  echo "No booted simulator. Start one in Xcode (⌘R) and try again." >&2
  exit 1
fi
xcrun simctl io booted screenshot "$FILE"
echo "Saved $FILE"