#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "======================================="
echo "        KINETIX BUILD SYSTEM"
echo "        Velocity v0.3.1-dev"
echo "======================================="

BASE="original/KinetiX-Atomic.iso"
SFS="${KX_ROOTFS:-iso/fedora.sfs}"

mkdir -p builds/system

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

WORK=$(mktemp -d "$PWD/builds/system/.work-XXXXXXXX")

trap 'rm -rf -- "$WORK"' EXIT

echo "[2/6] Preparing initramfs"

cp -a initramfs "$WORK/initramfs"

echo "[3/6] Installing KinetiX components"

rsync -a --delete src/ "$WORK/initramfs/app/"

python3 scripts/game-catalog.py "$WORK/initramfs/app"

cat > "$WORK/initramfs/app/build-info" <<INFO
VERSION=0.3.1-dev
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

NAME="KinetiX-System-$(date +%Y%m%d-%H%M%S).iso"
OUTPUT="builds/system/$NAME"

if [ -e "$OUTPUT" ]; then
    echo "Build already exists"
    exit 1
fi

xorriso \
    -indev "$BASE" \
    -outdev "$WORK/system.iso" \
    -map "$WORK/init.gz" /init.gz \
    -map "$SFS" /fedora.sfs \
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

ln -sfn "$NAME" builds/system/latest.iso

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
