#!/bin/bash
# Separate Firefox instance routed only through Tor. Fails closed if Tor is down.
APP="$(cd "$(dirname "$0")/../../.." && pwd)"
D="$HOME/Library/Application Support/Snowflake/tor"
mkdir -p "$D/profile" "$D/data"
TOR="$APP/Contents/Resources/snowflake/tor/tor/tor"
[ -x "$TOR" ] || { osascript -e 'display alert "Tor is missing" message "Run build.sh again."'; exit 1; }
if pgrep -f -- "-profile $D/profile" >/dev/null; then
  osascript -e 'display alert "A Tor window is already open" message "Press Command-N inside it for another."'; exit 0
fi
cat > "$D/profile/user.js" <<'P'
user_pref("network.proxy.type", 1);
user_pref("network.proxy.socks", "127.0.0.1");
user_pref("network.proxy.socks_port", 9250);
user_pref("network.proxy.socks_version", 5);
user_pref("network.proxy.socks_remote_dns", true);
user_pref("network.proxy.failover_direct", false);
user_pref("network.proxy.allow_bypass", false);
user_pref("network.proxy.no_proxies_on", "");
user_pref("network.trr.mode", 5);
user_pref("media.peerconnection.enabled", false);
user_pref("privacy.resistFingerprinting", true);
user_pref("privacy.resistFingerprinting.letterboxing", true);
user_pref("browser.privatebrowsing.autostart", true);
user_pref("browser.startup.page", 1);
user_pref("browser.startup.homepage", "about:blank");
user_pref("network.dns.blockDotOnion", false);
P
# Open the Tor page itself as the first tab
H="file://$APP/Contents/Resources/snowflake/tor.html"
echo "user_pref(\"browser.startup.homepage\", \"${H// /%20}\");" >> "$D/profile/user.js"
nc -z 127.0.0.1 9250 || "$TOR" --SocksPort 9250 --DataDirectory "$D/data" --__OwningControllerProcess $$ >"$D/tor.log" 2>&1 &
exec "$APP/Contents/MacOS/firefox" -no-remote -profile "$D/profile"
