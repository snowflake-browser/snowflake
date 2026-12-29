#!/bin/bash
S="$(cd "$(dirname "$0")" && pwd)"; D="$HOME/.local/share/snowflake-tor"
mkdir -p "$D/profile" "$D/data"; cp "$S/tor-user.js" "$D/profile/user.js"
H="file://$S/tor.html"
echo "user_pref(\"browser.startup.homepage\", \"${H// /%20}\");" >> "$D/profile/user.js"
[ -x "$S/tor/tor/tor" ] || exit 1
(echo > /dev/tcp/127.0.0.1/9250) 2>/dev/null || LD_LIBRARY_PATH="$S/tor/tor" "$S/tor/tor/tor" --SocksPort 9250 --DataDirectory "$D/data" --__OwningControllerProcess $$ >"$D/tor.log" 2>&1 &
exec "$S/../firefox" -no-remote -profile "$D/profile"
