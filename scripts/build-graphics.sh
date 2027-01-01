#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

IMAGE="kinetix-graphics:0.3.2"
OUT="builds/graphics"

echo "========================================"
echo " KINETIX GRAPHICS RUNTIME"
echo " Velocity v0.3.2-dev"
echo "========================================"

docker image inspect "$IMAGE" >/dev/null

mkdir -p "$OUT"

WORK=$(mktemp -d "$PWD/$OUT/.work-XXXXXXXX")

CID=""

cleanup() {
    if [ -n "$CID" ]; then
        docker rm -f "$CID" >/dev/null 2>&1 || true
    fi
    chmod -R u+rwX "$WORK" 2>/dev/null || true
    rm -rf -- "$WORK"
}

trap cleanup EXIT

ROOT="$WORK/runtime"

mkdir -p "$ROOT/usr/bin"
mkdir -p "$ROOT/usr/share"
mkdir -p "$ROOT/etc"

echo "[1/6] Preparing Fedora container"

CID=$(docker create "$IMAGE")

echo "[2/6] Extracting runtime libraries"

echo "[Graphics] Streaming Fedora libraries"

docker cp "$CID:/usr/lib64" - |
    tar --no-same-owner         --no-same-permissions         --delay-directory-restore         -xf - -C "$ROOT/usr/"

chmod -R u+rX "$ROOT/usr/lib64"

echo "[Graphics] Libraries extracted successfully"


ln -s usr/lib64 "$ROOT/lib64"

echo "[3/6] Extracting graphics configuration"

for directory in vulkan glvnd drirc.d; do
    docker cp \
        "$CID:/usr/share/$directory" \
        "$ROOT/usr/share/" ||
        echo "Optional directory unavailable: $directory"
done

echo "[4/6] Installing graphics diagnostics"

for binary in eglinfo vulkaninfo; do
    docker cp -L \
        "$CID:/usr/bin/$binary" \
        "$ROOT/usr/bin/"
done

mkdir -p "$ROOT/dev"
mkdir -p "$ROOT/proc"
mkdir -p "$ROOT/sys"
mkdir -p "$ROOT/run"
mkdir -p "$ROOT/tmp"

chmod 1777 "$ROOT/tmp"

cat > "$ROOT/runtime-info" <<INFO
NAME=KinetiX-Graphics
VERSION=0.3.2-dev
BASE=Fedora-45
ARCH=x86_64
BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)
INFO

echo "[5/6] Validating runtime contents"

test -x "$ROOT/usr/bin/eglinfo"
test -x "$ROOT/usr/bin/vulkaninfo"
test -d "$ROOT/usr/lib64/dri"
test -d "$ROOT/usr/share/vulkan/icd.d"
test -d "$ROOT/usr/share/glvnd/egl_vendor.d"
test -e "$ROOT/usr/lib64/ld-linux-x86-64.so.2"

echo "Uncompressed runtime size:"
du -sh "$ROOT"

echo "[6/6] Compressing graphics runtime"

mksquashfs \
    "$ROOT" \
    "$WORK/graphics.sfs" \
    -noappend \
    -comp zstd \
    -Xcompression-level 12 \
    -b 131072 \
    -processors 2 \
    -all-root

unsquashfs -s "$WORK/graphics.sfs" >/dev/null

mv "$WORK/graphics.sfs" "$OUT/graphics.sfs"

sha256sum "$OUT/graphics.sfs" \
    > "$OUT/graphics.sfs.sha256"

echo
echo "========================================"
echo " GRAPHICS RUNTIME PACKAGED"
echo "========================================"

ls -lh "$OUT/graphics.sfs"

df -h .
