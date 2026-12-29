#!/bin/bash
# Packs the installed Snowflake.app into a styled DMG in Downloads.
set -euo pipefail
cd "$(dirname "$0")"
APP="$HOME/Applications/Snowflake.app"
[ -d "$APP" ] || { echo "Run build.sh first: $APP is missing."; exit 1; }
hdiutil detach /Volumes/Snowflake -quiet 2>/dev/null || true
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ditto "$APP" "$T/Snowflake.app"
OUT="$HOME/Downloads/Snowflake.dmg"; rm -f "$OUT"
mkdir "$T.s"; cp create-dmg "$T.s/"; mkdir "$T.s/support"; cp template.applescript eula-resources-template.xml "$T.s/support/"
bash "$T.s/create-dmg" --volname Snowflake --volicon "$APP/Contents/Resources/firefox.icns" \
  --background "$PWD/background.png" --window-size 640 400 --icon-size 112 --text-size 13 \
  --icon Snowflake.app 170 200 --hide-extension Snowflake.app --app-drop-link 470 200 \
  "$OUT" "$T"
open "$OUT"
