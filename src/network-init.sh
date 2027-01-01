#!/bin/bash

echo "[Network] Starting KinetiX networking"

modprobe virtio_pci 2>/dev/null || true
modprobe virtio_net 2>/dev/null || true

ip link set lo up

INTERFACE=""

for attempt in $(seq 1 10); do

    for DEVICE in /sys/class/net/*; do

        [ -e "$DEVICE/address" ] || continue

        MAC=$(cat "$DEVICE/address")

        if [ "$MAC" = "52:54:00:4b:58:01" ]; then

            INTERFACE="${DEVICE##*/}"

            break
        fi

    done

    [ -n "$INTERFACE" ] && break

    sleep 1

done

if [ -z "$INTERFACE" ]; then

    echo "[Network] ERROR: VirtIO adapter not detected"

    ls -l /sys/class/net

    exit 1

fi

echo "[Network] Adapter detected: $INTERFACE"

ip link set "$INTERFACE" up || exit 1

ip addr replace \
    10.0.2.15/24 \
    dev "$INTERFACE" || exit 1

ip route replace default \
    via 10.0.2.2 \
    dev "$INTERFACE" || exit 1

# Configure the live guest resolver.
cat > /run/kinetix-resolv.conf <<DNS
nameserver 10.0.2.3
options timeout:3 attempts:2
DNS

cp --remove-destination \
    /run/kinetix-resolv.conf \
    /etc/resolv.conf || {
        echo "[Network] ERROR: DNS configuration failed"
        exit 1
    }

echo "[Network] IP address configured"
echo "[Network] Gateway configured"
echo "[Network] DNS configured"

ip -4 addr show "$INTERFACE"

ip route show

cat /etc/resolv.conf

echo "[Network] Network initialization complete"
