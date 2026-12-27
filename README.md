# Snowflake

A privacy-focused browser built on Firefox ESR. It blocks ads, has a Tor window and keeps you signed in after quitting.

## Install
- **macOS:** `bash build.sh` (then `bash make-dmg.sh` if you want a DMG)
- **Windows:** `powershell -ExecutionPolicy Bypass -File windows\build.ps1`
- **Linux (early):** `bash linux/build.sh`

The scripts download Firefox from Mozilla and Tor from the Tor Project. Run them again every few weeks for security updates.

## Good to know
- The Tor window is not Tor Browser. If your safety depends on it, use Tor Browser.
- Not affiliated with Mozilla, the Tor Project, Mullvad or Ahmia.
- Please don't share built copies: they are modified Firefox.

## Third-party files
- `create-dmg` and `support/`: see `create-dmg-LICENSE`
- `ahmia.png`: see `ahmia-LICENSE`

## License
Snowflake is open source under the MIT License (see `LICENSE`). Third-party files keep their own licenses, and Firefox and Tor, which the scripts download, keep theirs.
