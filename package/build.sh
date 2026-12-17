#!/bin/sh
# Run on the matching x86_64 RenkuOS system with native package tools.
set -eu
HERE=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BIN=${1:?directory containing smbios, usb_hid, mcp89_backlight, macbook71_keys}
VERSION=r1~beta6_hrev60072_269_dirty
package list /boot/system/packages/haiku-*.hpkg | grep -F "version: $VERSION-1" >/dev/null
[ "$(uname -m)" = x86_64 ]
STAGE=$(mktemp -d /tmp/macbook-fnkey.XXXXXX)
trap 'rm -rf "$STAGE"' EXIT HUP INT TERM
mkdir -p "$STAGE/add-ons/kernel/generic" "$STAGE/add-ons/kernel/drivers/bin" \
 "$STAGE/add-ons/kernel/drivers/dev/input" "$STAGE/add-ons/kernel/drivers/dev/power" \
 "$STAGE/add-ons/input_server/filters" "$STAGE/documentation/packages/macbook-fnkey"
# The patched modules, under the paths of the base system's own.
for entry in generic/smbios drivers/bin/usb_hid; do
 cat "$BIN/${entry##*/}" > "$STAGE/add-ons/kernel/$entry"
done
cp "$BIN/mcp89_backlight" "$STAGE/add-ons/kernel/drivers/bin/"
cp "$BIN/macbook71_keys" "$STAGE/add-ons/input_server/filters/"
chmod 755 "$STAGE/add-ons/kernel/generic/smbios" "$STAGE/add-ons/kernel/drivers/bin/"* "$STAGE/add-ons/input_server/filters/macbook71_keys"
touch "$STAGE/add-ons/kernel/generic/smbios" "$STAGE/add-ons/kernel/drivers/bin/"* "$STAGE/add-ons/input_server/filters/macbook71_keys"
ln -s ../../bin/usb_hid "$STAGE/add-ons/kernel/drivers/dev/input/usb_hid"
ln -s ../../bin/mcp89_backlight "$STAGE/add-ons/kernel/drivers/dev/power/mcp89_backlight"
cp "$HERE/README"*.md "$HERE/migration.md" "$HERE/macbook71-function-keys.patch" "$STAGE/documentation/packages/macbook-fnkey/"
cp -R "$HERE/package" "$STAGE/documentation/packages/macbook-fnkey/"
cat > "$STAGE/.PackageInfo" <<EOF
name macbook_fnkey
version 1.0.0-2
architecture x86_64
summary "MacBook7,1 function keys and native MCP89 brightness control"
description "Function keys for the 2010 MacBook7,1 ANSI keyboard. Includes patched USB HID and SMBIOS modules, a native MCP89 backlight driver and an input filter. F1/F2 brightness was verified on hardware. Reboot after installation or removal. Requires the matching RenkuOS system build."
vendor RENKU
packager "RENKU <renku@localhost>"
licenses { "MIT" }
copyrights { "2001-2026 Haiku, Inc. et al" "2026 rainygirl" }
provides { macbook_fnkey = 1.0.0 }
requires { haiku == $VERSION }
flags { system_package }
EOF
# No file attributes in the package. Copies of installed files would bring
# packagefs's SYS:PACKAGE and SYS:PACKAGE_FILE along (1.0.0-1 had them on
# usb_hid and smbios), and nothing here needs a type or an icon.
find "$STAGE" -exec rmattr -P -p '*' {} + 2>/dev/null || true
mkdir -p "$HERE/dist"
OUT="$HERE/dist/macbook_fnkey-1.0.0-2-x86_64.hpkg"
package create -C "$STAGE" "$OUT"
if package list -a "$OUT" | grep -q '^ *<'; then
 echo "$OUT has file attributes:" >&2
 package list -a "$OUT" | grep -B1 '^ *<' >&2
 rm -f "$OUT"; exit 1
fi
package list "$OUT"
sha256sum "$OUT"
