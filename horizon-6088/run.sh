#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/build-env.sh
out="$KX_BUILD/horizon-6088"
sha256sum -c "$out/menu.iso.sha256"
envdir="$KX_TEMP/kx88env"
if ! "$envdir/bin/python" -c 'import aiohttp' 2>/dev/null; then
 python3 -m venv "$envdir"
 "$envdir/bin/python" -m pip install 'aiohttp>=3.12,<4'
fi
work=$(mktemp -d "$KX_TEMP/kx88-XXXXXXXX")
web="$work/web"
mkdir "$web"
pid=""
cleanup(){
 if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
 rm -rf -- "$work"
}
trap cleanup EXIT
cp -RL /usr/share/novnc/. "$web/"
cp horizon-6088/kx-menu.js "$web/"
cp src/mark.png "$web/kx-mark.png"
cp src/fonts/KinetiXSans-SemiBold.ttf "$web/kx-font.ttf"
sed -i 's|</body>|<script src="kx-menu.js"></script></body>|' "$web/vnc.html"
grep -q 'kx-menu.js' "$web/vnc.html"
if [ -f kx-gap/guard.js ]; then
 cp kx-gap/guard.js "$web/kx-gap.js"
 sed -i 's|</body>|<script src="kx-gap.js"></script></body>|' "$web/vnc.html"
fi
if [ -f system/input/gamepad.js ]; then
 printf '\n;\n' >> "$web/app/ui.js"
 sed 's/const deadzone = 0.45/const deadzone = window.kxZone || 0.45/;s/!document.hasFocus()/window.kxBlockPad || !document.hasFocus()/;s/send("menu", button(9))/send("menu", !window.kxInApp \&\& button(9))/' system/input/gamepad.js >> "$web/app/ui.js"
fi
qemu-system-x86_64 -name KinetiX-6088 -machine q35 -accel tcg,thread=multi -cpu max -m 3072 -smp 2 \
 -cdrom "$out/menu.iso" -boot d -snapshot -vga none -device virtio-vga \
 -device qemu-xhci,id=xhci -device usb-tablet,bus=xhci.0 -display none -vnc 127.0.0.1:8 \
 -serial file:"$out/boot.log" -serial "unix:$work/ctl,server=on,wait=off" \
 -nic user,model=virtio-net-pci,mac=52:54:00:4b:58:01,ipv6=off &
pid=$!
for i in {1..100}; do
 kill -0 "$pid"
 [ ! -S "$work/ctl" ] || break
 sleep .1
done
echo 'Open private port 6088 at /vnc.html?autoconnect=true&path=websockify'
"$envdir/bin/python" horizon-6088/bridge.py "$web" "$work/ctl" "$out/titles.json"
