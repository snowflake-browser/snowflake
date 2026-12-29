#!/bin/bash
# Installs Snowflake for this user. Needs curl, unzip, zip, tar, xz. x86_64 only.
set -euo pipefail
cd "$(dirname "$0")"
D="$HOME/.local/share/snowflake-browser"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
if [ -n "${FF_DIR:-}" ]; then cp -r "$FF_DIR" "$T/firefox"; else
  curl -fL --proto '=https' "https://download.mozilla.org/?product=firefox-esr-latest-ssl&os=linux64&lang=en-US" | tar -xJ -C "$T"
fi
rm -rf "$D"; mkdir -p "$(dirname "$D")"; mv "$T/firefox" "$D"
mkdir -p "$D/distribution" "$D/defaults/pref" "$D/snowflake"
cp policies.json "$D/distribution/"; cp autoconfig.js "$D/defaults/pref/"; cp snowflake.cfg "$D/"
cp theme.css home.html logo.png flake.png tab.png tor.html ahmia.png tor-user.js "$D/snowflake/"
cp tor-window-linux.sh "$D/snowflake/tor-window.sh"
for J in "$D/omni.ja" "$D/browser/omni.ja"; do
  rm -rf "$T/o"; mkdir "$T/o"; unzip -qo "$J" -d "$T/o" 2>/dev/null || true
  find "$T/o" \( -name brand.ftl -o -name brand.properties \) -exec sed -E -i '/^(-brand-[a-z-]*name|brand[A-Za-z]*Name)/ s/(Mozilla )?Firefox( ESR)?/Snowflake/g' {} +
  find "$T/o" -path '*content/branding/*' \( -name 'icon*.png' -o -name 'about*.png' \) -exec cp logo.png {} \;
  find "$T/o" \( -name '*.ftl' -o -name '*.properties' \) -exec perl -pi -e 's/\bFirefox\b/Snowflake/g' {} +
  find "$T/o" -path '*illustrations/shield*.svg' | while read -r f; do
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><image width="128" height="128" href="data:image/png;base64,%s"/></svg>' "$(base64 -w0 logo.png)" > "$f"
  done
  # Melting snowflake and our own wording on error pages
  find "$T/o" -path '*illustrations/*' \( -name 'kit-*.svg' -o -name no-connection.svg -o -name security-error.svg -o -name error-malformed-url.svg \) -exec cp melt.svg {} \;
  find "$T/o" -name '*.ftl' -exec perl -pi errors.pl {} +
  rm "$J"; (cd "$T/o" && zip -0DqrX "$J" .)
done
for i in "$D"/browser/chrome/icons/default/*.png; do [ -f "$i" ] && cp logo.png "$i"; done
if [ -z "${SKIP_TOR:-}" ]; then
  V=$(curl -fsSL https://aus1.torproject.org/torbrowser/update_3/release/downloads.json | grep -o '"version": *"[^"]*"' | head -1 | cut -d'"' -f4)
  U="https://archive.torproject.org/tor-package-archive/torbrowser/$V"; F="tor-expert-bundle-linux-x86_64-$V.tar.gz"
  curl -fL -o "$T/$F" "$U/$F"; curl -fsSL "$U/sha256sums-signed-build.txt" | grep " $F\$" | (cd "$T" && sha256sum -c -)
  mkdir "$D/snowflake/tor"; tar -xzf "$T/$F" -C "$D/snowflake/tor"
fi
mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/snowflake-browser.desktop" <<D
[Desktop Entry]
Type=Application
Name=Snowflake
Exec="$D/firefox" --name snowflake %u
Icon=$D/snowflake/logo.png
Categories=Network;WebBrowser;
StartupWMClass=snowflake
D
echo "Done. Open Snowflake from your apps menu."
