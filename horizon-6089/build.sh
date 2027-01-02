#!/usr/bin/env bash
set -euo pipefail
umask 022
cd "$(dirname "$0")/.."
source scripts/build-env.sh
base="$KX_BUILD/horizon-6088/menu.iso"
out="$KX_BUILD/horizon-6089"
mkdir -p "$out"
sha256sum -c "$base.sha256"
work=$(mktemp -d "$KX_TEMP/kx88-XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
xorriso -osirrox on -indev "$base" -extract /init.gz "$work/init.gz" -end
chmod u+w "$work/init.gz"
python3 horizon-6089/patch89.py "$work"
(
 cd "$work/patch"
 find app -mindepth 1 -print0 | cpio --null -o -H newc --owner=0:0 | gzip -1
) >> "$work/init.gz"
gzip -t "$work/init.gz"
xorriso -indev "$base" -outdev "$work/menu.iso" -overwrite on -map "$work/init.gz" /init.gz -boot_image any replay -commit -end
mv "$work/menu.iso" "$out/menu.iso"
cp "$KX_BUILD/horizon-6088/titles.json" "$out/"
sha256sum "$out/menu.iso" > "$out/menu.iso.sha256"
sha256sum -c "$out/menu.iso.sha256"
