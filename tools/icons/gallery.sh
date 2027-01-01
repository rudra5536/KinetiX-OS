#!/usr/bin/env bash

set -euo pipefail

BASE="https://raw.githubusercontent.com/lucide-icons/lucide/main/icons"

mkdir -p tools/icons/svg
mkdir -p src/assets/icons

ICONS=(
    images
    image
    trash-2
    maximize
    minimize
    chevron-left
    chevron-right
    rotate-ccw
    x
    check
    camera
    info
    calendar
    archive-restore
)

for ICON in "${ICONS[@]}"; do

    echo "Installing $ICON"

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

echo "Gallery icons installed."
