#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

OUT="builds/graphics"
SFS="$OUT/graphics.sfs"

echo "========================================"
echo " KINETIX GRAPHICS VALIDATION"
echo " Velocity v0.3.2"
echo "========================================"

sha256sum -c "$SFS.sha256"

WORK=$(mktemp -d "$PWD/$OUT/.test-XXXXXXXX")
IMAGE=""

cleanup() {
    if [ -n "$IMAGE" ]; then
        docker image rm "$IMAGE" >/dev/null 2>&1 || true
    fi

    chmod -R u+rwX "$WORK" 2>/dev/null || true
    rm -rf -- "$WORK"
}

trap cleanup EXIT

echo "[1/5] Extracting graphics runtime"

unsquashfs -no-progress \
    -d "$WORK/root" "$SFS"

echo "[2/5] Creating isolated test image"

IMAGE=$(tar -C "$WORK/root" -cf - . |
    docker import -)

echo "Image: $IMAGE"

echo "[3/5] Testing OpenGL"

docker run --rm \
    --network none \
    --read-only \
    --tmpfs /tmp \
    -e LIBGL_ALWAYS_SOFTWARE=1 \
    -e EGL_PLATFORM=surfaceless \
    -e XDG_RUNTIME_DIR=/tmp \
    "$IMAGE" \
    /usr/bin/eglinfo -B \
    > "$OUT/opengl-test.log" 2>&1 || true

grep -Ei \
    'renderer|OpenGL core profile version|error|failed|not found' \
    "$OUT/opengl-test.log" || true

echo
echo "[4/5] Testing Vulkan"

docker run --rm \
    --network none \
    --read-only \
    --tmpfs /tmp \
    -e XDG_RUNTIME_DIR=/tmp \
    -e VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.x86_64.json \
    "$IMAGE" \
    /usr/bin/vulkaninfo --summary \
    > "$OUT/vulkan-test.log" 2>&1 || true

grep -Ei \
    'deviceName|deviceType|apiVersion|driverName|error|failed|not found' \
    "$OUT/vulkan-test.log" || true

echo
echo "[5/5] Validation results"

FAIL=0

if grep -Eiq 'renderer:.*llvmpipe' "$OUT/opengl-test.log"; then
    echo "OPENGL: PASS"
else
    echo "OPENGL: FAILED"
    tail -25 "$OUT/opengl-test.log"
    FAIL=1
fi

if grep -Eiq 'deviceName.*llvmpipe' "$OUT/vulkan-test.log"; then
    echo "VULKAN: PASS"
else
    echo "VULKAN: FAILED"
    tail -25 "$OUT/vulkan-test.log"
    FAIL=1
fi

echo
echo "========================================"

if [ "$FAIL" -eq 0 ]; then
    echo "GRAPHICS RUNTIME SMOKE TEST PASSED"
else
    echo "GRAPHICS RUNTIME REQUIRES FIXES"
fi

echo "========================================"

exit "$FAIL"
