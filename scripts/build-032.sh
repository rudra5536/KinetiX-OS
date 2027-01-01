#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "======================================="
echo "        KINETIX BUILD SYSTEM"
echo "        Velocity v0.3.2-dev"
echo "======================================="

BASE="original/KinetiX-Atomic.iso"
SFS="${KX_ROOTFS:-iso/fedora.sfs}"

mkdir -p builds/graphics-iso

for tool in xorriso unsquashfs rsync cpio gzip python3; do
    command -v "$tool" >/dev/null || {
        echo "Missing dependency: $tool"
        exit 1
    }
done

for file in "$BASE" "$SFS" initramfs/init src/session; do
    if [ ! -s "$file" ]; then
        echo "Missing or empty: $file"
        exit 1
    fi
done

echo
echo "[1/6] Validating Fedora filesystem"

unsquashfs -s "$SFS" >/dev/null

WORK=$(mktemp -d "$PWD/builds/graphics-iso/.work-XXXXXXXX")

trap 'rm -rf -- "$WORK"' EXIT

echo "[2/6] Preparing initramfs"

cp -a initramfs "$WORK/initramfs"

echo "[3/6] Installing KinetiX components"

rsync -a --delete src/ "$WORK/initramfs/app/"

echo "[Graphics] Installing runtime service"

sha256sum -c builds/graphics/graphics.sfs.sha256

cp system/graphics/graphics-init.sh \
    "$WORK/initramfs/app/"

cp system/graphics/graphics-test.py \
    "$WORK/initramfs/app/"

python3 - "$WORK/initramfs/app/session" <<'PATCH'
from pathlib import Path
import sys

p = Path(sys.argv[1])
s = p.read_text()

anchor = 'asplayer ./kinetixd &'

if anchor not in s:
    raise SystemExit("Session anchor missing")

s = s.replace(
    anchor,
    anchor + '\n' +
    'echo "[Velocity] Starting graphics service"\n' +
    '/bin/bash /run/kinetix/graphics-init.sh &\n',
    1
)

p.write_text(s)
PATCH


python3 scripts/game-catalog.py "$WORK/initramfs/app"

cat > "$WORK/initramfs/app/build-info" <<INFO
VERSION=0.3.2-dev
CODENAME=Velocity
BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)
ARCH=x86_64
INFO

echo "[4/6] Compressing initramfs"

(
    cd "$WORK/initramfs"
    find . -print0 |
        cpio --null -o --format=newc --owner=0:0 |
        gzip -6 > "$WORK/init.gz"
)

echo "[5/6] Creating bootable system ISO"

NAME="KinetiX-Graphics-$(date +%Y%m%d-%H%M%S).iso"
OUTPUT="builds/graphics-iso/$NAME"

if [ -e "$OUTPUT" ]; then
    echo "Build already exists"
    exit 1
fi

xorriso \
    -indev "$BASE" \
    -outdev "$WORK/system.iso" \
    -map "$WORK/init.gz" /init.gz \
    -map "$SFS" /fedora.sfs \
    -map builds/graphics/graphics.sfs /graphics.sfs \
    -boot_image any replay \
    -commit \
    -end

echo "[6/6] Verifying embedded filesystem"

xorriso \
    -osirrox on \
    -indev "$WORK/system.iso" \
    -extract /fedora.sfs "$WORK/verify.sfs" \
    -end

cmp "$SFS" "$WORK/verify.sfs"

mv "$WORK/system.iso" "$OUTPUT"

sha256sum "$OUTPUT" > "$OUTPUT.sha256"

ln -sfn "$NAME" builds/graphics-iso/latest.iso

echo
echo "======================================="
echo " SYSTEM BUILD SUCCESSFUL"
echo "======================================="

ls -lh "$OUTPUT"

echo
echo "Filesystem verification passed."
echo "Existing development ISO preserved."
echo

df -h .
