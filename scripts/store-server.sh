#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

echo "KinetiX Store Server"
echo "Listening on port 47830"

python3 -m http.server \
  47830 \
  --bind 127.0.0.1 \
  --directory store-server
