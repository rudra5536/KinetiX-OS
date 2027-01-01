#!/bin/bash

export PATH=/usr/bin:/usr/sbin

GFX="/run/graphics"
IMAGE="/run/live/media/graphics.sfs"

echo "[KX-GFX] Initializing graphics runtime"

if [ ! -f "$IMAGE" ]; then
    echo "[KX-GFX] ERROR: graphics.sfs missing"
    exit 1
fi

mkdir -p "$GFX"

if ! mount -t squashfs -o loop,ro,nosuid,nodev \
    "$IMAGE" "$GFX"; then

    echo "[KX-GFX] ERROR: Runtime mount failed"
    exit 1
fi

echo "[KX-GFX] Graphics runtime mounted"

mount -t tmpfs \
    -o size=64M,mode=1777,nosuid,nodev \
    tmpfs "$GFX/tmp" || exit 1

mount -t proc -o nosuid,nodev,noexec \
    proc "$GFX/proc" || exit 1

mount -t tmpfs -o size=1M,nosuid \
    tmpfs "$GFX/dev" || exit 1

for device in null zero random urandom; do
    touch "$GFX/dev/$device"
    mount --bind "/dev/$device" "$GFX/dev/$device" || exit 1
done

mkdir -p "$GFX/tmp/runtime"
chown 1000:1000 "$GFX/tmp/runtime"
chmod 700 "$GFX/tmp/runtime"

echo "[KX-GFX] Starting software graphics diagnostics"

python3 -B /run/kinetix/graphics-test.py

echo "[KX-GFX] Diagnostics completed"
