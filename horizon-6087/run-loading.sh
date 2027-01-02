#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/build-env.sh
out="$KX_BUILD/horizon-6087"
sha256sum -c "$out/native.iso.sha256"
web=$(mktemp -d "$KX_TEMP/vnc87-XXXXXXXX")
pid=""
cleanup(){
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
    rm -rf -- "$web"
}
trap cleanup EXIT
cp -RL /usr/share/novnc/. "$web/"
python3 kx-gap/install.py "$web"
if [ -s system/input/gamepad.js ] && grep -q 'UI\.rfb' "$web/app/ui.js"; then
    printf '\n;\n' >> "$web/app/ui.js"
    cat system/input/gamepad.js >> "$web/app/ui.js"
fi
qemu-system-x86_64 -name KinetiX-Horizon-6087 -machine q35 \
    -accel tcg,thread=multi -cpu max -m 3072 -smp 2 \
    -cdrom "$out/native.iso" -boot d -snapshot -vga none \
    -device virtio-vga -device qemu-xhci,id=xhci -device usb-tablet,bus=xhci.0 \
    -display none -vnc 127.0.0.1:7 -serial file:"$out/boot.log" \
    -nic user,model=virtio-net-pci,mac=52:54:00:4b:58:01,ipv6=off &
pid=$!
sleep 2
kill -0 "$pid"
echo 'Open private port 6087 at /vnc.html'
websockify --web="$web/" 127.0.0.1:6087 127.0.0.1:5907
