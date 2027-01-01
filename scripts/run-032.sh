#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

ISO="builds/graphics-iso/latest.iso"
PLAYER="disks/player.img"
BACKUP="disks/backup.img"

RAM="${KX_RAM:-2048}"
CPUS="${KX_CPUS:-2}"

echo "======================================"
echo "       KINETIX OS / VELOCITY"
echo "          v0.3.2-dev GRAPHICS TEST"
echo "======================================"

for file in "$ISO" "$PLAYER" "$BACKUP"; do
    if [[ ! -f "$file" ]]; then
        echo "Missing file: $file"
        exit 1
    fi
done

for tool in qemu-system-x86_64 websockify blkid; do
    command -v "$tool" >/dev/null || {
        echo "Missing tool: $tool"
        exit 1
    }
done

check_disk() {
    local file="$1"
    local expected="$2"
    local label type

    label=$(blkid -p -s LABEL -o value "$file" || true)
    type=$(blkid -p -s TYPE -o value "$file" || true)

    if [[ "$label" != "$expected" || "$type" != "ext4" ]]; then
        echo "Invalid storage image: $file"
        echo "Expected EXT4 / $expected"
        exit 1
    fi
}

check_disk "$PLAYER" KXPLAYER
check_disk "$BACKUP" KXBACKUP

echo "Player disk: Ready"
echo "Backup disk: Ready"
echo "RAM: $RAM MB"
echo "CPU cores: $CPUS"

mkdir -p builds

VM_PID=""
WEB_PID=""

cleanup() {
    echo "Stopping development environment..."

    if [[ -n "$WEB_PID" ]]; then
        kill "$WEB_PID" 2>/dev/null || true
    fi

    if [[ -n "$VM_PID" ]]; then
        kill "$VM_PID" 2>/dev/null || true
    fi

    wait || true
}

trap cleanup EXIT
trap 'exit 130' INT TERM

qemu-system-x86_64 \
    -name "KinetiX Velocity" \
    -snapshot -accel tcg \
    -cpu max \
    -m "$RAM" \
    -smp "$CPUS" \
    -cdrom "$ISO" \
    -boot order=d \
    -drive file="$PLAYER",format=raw,if=virtio,index=0 \
    -drive file="$BACKUP",format=raw,if=virtio,index=1 \
    -vga std \
    -display none \
    -vnc 127.0.0.1:2 \
    -serial file:builds/graphics-iso/boot.log \
    -nic user,model=virtio-net-pci,mac=52:54:00:4b:58:01,ipv6=off &

VM_PID=$!

sleep 2

if ! kill -0 "$VM_PID" 2>/dev/null; then
    echo "QEMU failed to start."
    exit 1
fi

websockify \
    --web=/usr/share/novnc/ \
    127.0.0.1:6082 \
    127.0.0.1:5902 &

WEB_PID=$!

echo "======================================"
echo " Open private port 6082"
echo " Browser path: /vnc.html"
echo "======================================"

wait -n "$VM_PID" "$WEB_PID"
