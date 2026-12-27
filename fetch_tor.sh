#!/bin/bash
# Downloads the official Tor Expert Bundle (the tor binary the Tor Project builds for Tor Browser) for this Mac
# into Resources/tor, where build_app.sh picks it up and puts it inside Snowflake.app.
#
#   ./scripts/fetch_tor.sh                 # newest stable release
#   ./scripts/fetch_tor.sh 15.0.5          # a specific Tor Browser release number
#
# It stops on any mismatch:
#   1. SHA-256 of the download against sha256sums-signed-build.txt from the Tor Project
#   2. the OpenPGP signature of that file, made by the "Tor Browser Developers" key (needs gpg: brew install gnupg)
# SKIP_SIGNATURE=1 keeps only the hash check, which proves nothing against someone who controls the download server.
set -euo pipefail
cd "$(dirname "$0")/.."

EXPECTED_FPR="EF6E286DDA85EA2A4BA7DE684E2C6E8793298290"     # Tor Browser Developers signing key
case "$(uname -m)" in
  arm64)  ARCH="macos-aarch64" ;;
  x86_64) ARCH="macos-x86_64" ;;
  *) echo "error: unsupported architecture $(uname -m)" >&2; exit 1 ;;
esac

VERSION="${1:-}"
if [ -z "$VERSION" ]; then
  J=$(mktemp); curl -fsSL https://aus1.torproject.org/torbrowser/update_3/release/downloads.json -o "$J"
  VERSION="$(plutil -extract version raw -o - "$J")"; rm -f "$J"
fi
[ -n "$VERSION" ] || { echo "error: could not find the current Tor Browser version; pass it as an argument" >&2; exit 1; }
echo "Tor Expert Bundle for Tor Browser $VERSION ($ARCH)"

FILE="tor-expert-bundle-$ARCH-$VERSION.tar.gz"
BASES=("https://dist.torproject.org/torbrowser/$VERSION" "https://archive.torproject.org/tor-package-archive/torbrowser/$VERSION")
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT

get() {   # get <name>
  for b in "${BASES[@]}"; do curl -fsSL "$b/$1" -o "$WORK/$1" && return 0; done
  return 1
}
get "$FILE" || { echo "error: could not download $FILE (check the exact file name on https://www.torproject.org/download/tor/)" >&2; exit 1; }
get sha256sums-signed-build.txt || { echo "error: could not download sha256sums-signed-build.txt" >&2; exit 1; }

# 1. hash
WANT="$(grep -F "$FILE" "$WORK/sha256sums-signed-build.txt" | awk '{print tolower($1)}' | head -1)"
[ -n "$WANT" ] || { echo "error: $FILE is not listed in sha256sums-signed-build.txt" >&2; exit 1; }
GOT="$(shasum -a 256 "$WORK/$FILE" | awk '{print tolower($1)}')"
[ "$WANT" = "$GOT" ] || { echo "error: SHA-256 mismatch for $FILE (expected $WANT, got $GOT)" >&2; exit 1; }
echo "SHA-256 OK  ($GOT)"

# 2. signature
if [ "${SKIP_SIGNATURE:-0}" = "1" ]; then
  echo "warning: signature check skipped; only the SHA-256 from the same server was verified." >&2
elif ! command -v gpg >/dev/null 2>&1; then
  if [ "${REQUIRE_SIGNATURE:-0}" = "1" ]; then
    echo "error: gpg is required to verify the signature (install GnuPG)" >&2; exit 1
  fi
  echo "warning: gpg is not installed, so only the SHA-256 checksum (from torproject.org over HTTPS) was verified." >&2
  echo "         Install gnupg (install GnuPG) and run this again to also verify the OpenPGP signature." >&2
else
  get "$FILE.asc" || { echo "error: could not download $FILE.asc" >&2; exit 1; }
  export GNUPGHOME="$WORK/gnupg"; mkdir -m 700 "$GNUPGHOME"
  gpg --batch --auto-key-locate nodefault,wkd --locate-keys torbrowser@torproject.org >/dev/null 2>&1 || true
  if ! gpg --batch --with-colons --fingerprint torbrowser@torproject.org | grep -q "^fpr:::::::::$EXPECTED_FPR:"; then
    echo "error: the key fetched for torbrowser@torproject.org does not have the expected fingerprint $EXPECTED_FPR" >&2; exit 1
  fi
  gpg --batch --status-fd 1 --verify "$WORK/$FILE.asc" "$WORK/$FILE" 2>&1 | grep -q VALIDSIG \
    || { echo "error: signature verification FAILED" >&2; exit 1; }
  echo "OpenPGP signature OK (key $EXPECTED_FPR)"
fi

mkdir "$WORK/x"; tar -xzf "$WORK/$FILE" -C "$WORK/x"
TOR_BIN="$(find "$WORK/x" -type f -name tor | head -1)"
[ -n "$TOR_BIN" ] || { echo "error: no tor binary inside the bundle" >&2; exit 1; }

rm -rf Resources/tor; mkdir -p Resources/tor
cp -R "$WORK/x/." Resources/tor/
chmod -R u+rwX Resources/tor
printf 'Tor Browser %s / %s\nsha256 %s\nFetched %s\n' "$VERSION" "$FILE" "$GOT" "$(date -u +%FT%TZ)" > Resources/tor/VERSION.txt
# Apple-silicon Macs refuse to run unsigned programs: sign them (ad hoc) now.
if command -v codesign >/dev/null 2>&1; then
  find Resources/tor -type f | while IFS= read -r f; do
    if file "$f" | grep -q "Mach-O"; then codesign --force --sign - "$f" >/dev/null 2>&1 || true; fi
  done
fi

echo "Tor downloaded."
