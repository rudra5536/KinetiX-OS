#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "================================"
echo "    KinetiX OS Build System"
echo "================================"

mkdir -p builds

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

echo "[1/4] Preparing initramfs..."

cp -a initramfs "$WORK/initramfs"

echo "[2/4] Updating KinetiX application..."

rsync -a --delete src/ "$WORK/initramfs/app/"

echo "Building game catalog..."

python3 scripts/game-catalog.py "$WORK/initramfs/app"

echo "[3/4] Compressing initramfs..."

(
  cd "$WORK/initramfs"
  find . -print0 |
    cpio --null -o --format=newc --owner=0:0 |
    gzip -9 > "$WORK/init.gz"
)

echo "[4/4] Building bootable ISO..."

OUTPUT="builds/KinetiX-Dev-$(date +%Y%m%d-%H%M%S).iso"

xorriso \
  -indev original/KinetiX-Atomic.iso \
  -outdev "$OUTPUT" \
  -map "$WORK/init.gz" /init.gz \
  -boot_image any replay \
  -commit \
  -end

ln -sfn "$(basename "$OUTPUT")" builds/latest.iso

echo "================================"
echo " BUILD SUCCESSFUL"
echo "================================"

ls -lh "$OUTPUT"
