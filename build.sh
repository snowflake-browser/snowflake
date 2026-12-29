#!/bin/bash
# Builds Snowflake.app from official Firefox ESR. Re-run to get security updates.
set -euo pipefail
cd "$(dirname "$0")"
T=$(mktemp -d); trap 'hdiutil detach "$T/mnt" -quiet 2>/dev/null || true; rm -rf "$T"' EXIT
CACHE="$HOME/Library/Caches/Snowflake"; mkdir -p "$CACHE"
# Downloads are reused for 7 days, then fetched again for security updates
fresh() { [ -e "$1" ] && [ -n "$(find "$1" -maxdepth 0 -mtime -7)" ]; }
if ! fresh "$CACHE/ff.dmg"; then
  curl -fL --proto '=https' -o "$CACHE/ff.part" "https://download.mozilla.org/?product=firefox-esr-latest-ssl&os=osx&lang=en-US"
  mv "$CACHE/ff.part" "$CACHE/ff.dmg"
fi
cp "$CACHE/ff.dmg" "$T/ff.dmg"
hdiutil attach "$T/ff.dmg" -nobrowse -readonly -mountpoint "$T/mnt" -quiet
# Refuse anything not signed by Mozilla
codesign --verify --deep --strict -R='anchor apple generic and certificate leaf[subject.OU] = "43AQ936H96"' "$T/mnt/Firefox.app"
rm -rf Snowflake.app; ditto "$T/mnt/Firefox.app" Snowflake.app
C=Snowflake.app/Contents; R=$C/Resources
mkdir -p $R/distribution $R/defaults/pref $R/snowflake
cp policies.json $R/distribution/
cp autoconfig.js $R/defaults/pref/
cp snowflake.cfg $R/
cp ahmia.png tor.html tab.png flake.png logo.png theme.css home.html tor-window.sh $R/snowflake/
if fresh "$CACHE/tor"; then
  mkdir -p Resources; rm -rf Resources/tor; cp -R "$CACHE/tor" Resources/tor
else
  bash ./fetch_tor.sh
  rm -rf "$CACHE/tor"; cp -R Resources/tor "$CACHE/tor"; touch "$CACHE/tor"
fi
cp -R Resources/tor $R/snowflake/tor
cp AppIcon.icns $R/firefox.icns
# Every other icon in the bundle (documents, disk image) too
for i in $R/*.icns; do cp AppIcon.icns "$i"; done
# Rename Firefox to Snowflake in menus and settings
APPDIR=$PWD/Snowflake.app
for J in "$APPDIR/Contents/Resources/omni.ja" "$APPDIR/Contents/Resources/browser/omni.ja"; do
  rm -rf "$T/omni"; mkdir "$T/omni"
  unzip -qo "$J" -d "$T/omni" 2>/dev/null || true   # omni.ja triggers harmless warnings
  find "$T/omni" \( -name brand.ftl -o -name brand.properties \) | while read -r f; do
    sed -E '/^(-brand-[a-z-]*name|brand[A-Za-z]*Name)/ s/(Mozilla )?Firefox( ESR)?/Snowflake/g' "$f" > "$T/brand" && cat "$T/brand" > "$f"
  done
  # Swap the fox logos for the snowflake
  find "$T/omni" -path '*content/branding/*' \( -name 'icon*.png' -o -name 'about-logo*.png' -o -name about.png \) | while read -r f; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    sips -Z "$w" logo.png --out "$f" >/dev/null
  done
  find "$T/omni" -path '*content/branding/*' -name 'about-logo*.svg' | while read -r f; do
    printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><image width="512" height="512" href="data:image/png;base64,%s"/></svg>' "$(base64 -i logo.png | tr -d '\n')" > "$f"
  done
  find "$T/omni" -path '*content/branding/*' -name '*-wordmark.svg' | while read -r f; do
    echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 48"><text x="100" y="34" text-anchor="middle" font-family="-apple-system,sans-serif" font-size="32" fill="context-fill #5b8fd0">Snowflake</text></svg>' > "$f"
  done
  find "$T/omni" \( -name '*.ftl' -o -name '*.properties' \) -exec perl -pi -e 's/\bFirefox\b/Snowflake/g' {} +
  find "$T/omni" -path '*illustrations/shield*.svg' | while read -r f; do
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><image width="128" height="128" href="data:image/png;base64,%s"/></svg>' "$(base64 -i logo.png | tr -d '\n')" > "$f"
  done
  # Melting snowflake and our own wording on error pages
  find "$T/omni" -path '*illustrations/*' \( -name 'kit-*.svg' -o -name no-connection.svg -o -name security-error.svg -o -name error-malformed-url.svg \) -exec cp melt.svg {} \;
  find "$T/omni" -name '*.ftl' -exec perl -pi errors.pl {} +
  rm "$J"; (cd "$T/omni" && zip -0DqrX "$J" .)
done
P=$C/Info.plist; B=/usr/libexec/PlistBuddy
$B -c "Set :CFBundleName Snowflake" -c "Set :CFBundleIdentifier org.snowflake.browser" $P
$B -c "Set :CFBundleDisplayName Snowflake" $P 2>/dev/null || $B -c "Add :CFBundleDisplayName string Snowflake" $P
$B -c "Delete :CFBundleIconName" $P 2>/dev/null || true
rm -f $R/*.lproj/InfoPlist.strings
xattr -cr Snowflake.app
codesign --force --deep -s - Snowflake.app   # local ad-hoc signature
# Quit the old copy, install the new one, and open it
pkill -f "Snowflake.app/Contents/MacOS" 2>/dev/null || true
sleep 3
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/Snowflake.app"
ditto Snowflake.app "$HOME/Applications/Snowflake.app"
# Make macOS drop the old cached icon
touch "$HOME/Applications/Snowflake.app"
killall Dock 2>/dev/null || true
open "$HOME/Applications/Snowflake.app" --args -purgecaches
echo "Done. Snowflake v34 is installed in your home Applications folder."
