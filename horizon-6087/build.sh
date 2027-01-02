#!/usr/bin/env bash
set -euo pipefail
umask 022
cd "$(dirname "$0")/.."
source scripts/build-env.sh
out="$KX_BUILD/horizon-6087"
base="$KX_BUILD/horizon-6086/KinetiX-Horizon-Apps.iso"
mkdir -p "$out"
test -s "$base" || { echo 'Recreate the 6086 apps ISO first'; exit 1; }
sha256sum -c "$base.sha256"
work=$(mktemp -d "$KX_TEMP/preview-XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
python="$KX_TEMP/artenv/bin/python"
if ! "$python" -c 'import PIL' 2>/dev/null; then
    python3 -m venv "$KX_TEMP/artenv"
    "$python" -m pip install Pillow
fi
if [ ! -s system/native-apps/freedoom/cover.jpg ]; then
    "$python" scripts/freedoom-art.py "$KX_TEMP/freedoom-art"
fi
xorriso -osirrox on -indev "$base" -extract /init.gz "$work/init.gz" -end
chmod u+w "$work/init.gz"
"$python" horizon-6087/patch.py "$work"
(
    cd "$work/patch"
    find app -mindepth 1 -print0 | cpio --null -o -H newc --owner=0:0 | gzip -1
) >> "$work/init.gz"
gzip -t "$work/init.gz"
xorriso -indev "$base" -outdev "$work/native.iso" -overwrite on -map "$work/init.gz" /init.gz -boot_image any replay -commit -end
xorriso -indev "$work/native.iso" -ls / -- -report_el_torito plain -end
mv "$work/native.iso" "$out/native.iso"
sha256sum "$out/native.iso" > "$out/native.iso.sha256"
sha256sum -c "$out/native.iso.sha256"
echo '[KX87] Build ready'
