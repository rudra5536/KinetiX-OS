#!/usr/bin/env bash

set -euo pipefail

BASE="https://raw.githubusercontent.com/lucide-icons/lucide/main/icons"

mkdir -p src/assets/icons
mkdir -p tools/icons/svg

ICONS=(
    settings
    monitor
    volume-2
    wifi
    gamepad-2
    hard-drive
    cpu
    user-round
    clock
    sun
    moon
    bluetooth
    power
    rotate-cw
    memory-stick
    ethernet-port
    chevron-right
    chevron-left
    check
    x
    keyboard
    mouse
    info
    accessibility
    gauge
    headphones
    cable
    database
    circle-help
)

for ICON in "${ICONS[@]}"; do

    echo "Downloading $ICON"

    curl -fsSL --retry 3 \
      "$BASE/$ICON.svg" \
      -o "tools/icons/svg/$ICON.svg"

    sed -i \
      's/currentColor/#FFFFFF/g' \
      "tools/icons/svg/$ICON.svg"

    rsvg-convert \
      -w 96 \
      -h 96 \
      "tools/icons/svg/$ICON.svg" \
      -o "src/assets/icons/$ICON.png"

done

curl -fsSL --retry 3 \
  https://raw.githubusercontent.com/lucide-icons/lucide/main/LICENSE \
  -o src/assets/icons/LICENSE

echo "Lucide icons installed."
