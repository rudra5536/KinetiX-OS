#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
action=${1:-build}
case "$action" in build|run) ;; *) echo 'Use build or run'; exit 2;; esac
mkdir -p builds/cube
WORK=$(mktemp -d "$PWD/builds/cube/.tmp-XXXXXXXX")
cid=""
cleanup() {
    if [[ -n "$cid" ]]; then docker rm "$cid" >/dev/null || true; fi
    rm -rf -- "$WORK"
}
trap cleanup EXIT
export KX_CUBE_BIN="$WORK/cube"
python3 kx-cube/prepare.py "$WORK"
bash -n "$WORK/build"
bash -n "$WORK/run"
if [[ "$action" == run ]]; then
    iso=$(readlink -e builds/cube/latest.iso)
    sha256sum -c "$iso.sha256"
    export KX_RAM="${KX_RAM:-3072}"
    bash -c "$(cat "$WORK/run")" scripts/cube-run.sh
    exit
fi
sha256sum -c builds/graphics/graphics.sfs.sha256
command -v gcc >/dev/null || { echo 'Install build-essential in Codespaces first.'; exit 1; }
cid=$(docker create kinetix-graphics:0.3.2)
for lib in libGL.so.1 libEGL.so.1; do
    docker cp -L "$cid:/usr/lib64/$lib" "$WORK/$lib"
done
gcc -Wall -O2 kx-cube/cube.c -o "$KX_CUBE_BIN" -L"$WORK" \
    -Wl,--allow-shlib-undefined -l:libGL.so.1 -l:libEGL.so.1 -lm
# Check that the code actually creates a context and renders changing frames.
# Reuse the Fedora image without creating a permanent second image.
docker run --rm -i --network none kinetix-graphics:0.3.2 bash -ec '
    cd /tmp
    cat > cube
    chmod +x cube
    ./cube 6
    python3 -c "import glob,pathlib; a,b=[pathlib.Path(n).read_bytes() for n in glob.glob(\"[01].bmp\")]; assert len(a)==len(b)==480054 and a!=b and len(set(a[54:]))>5"
' < "$KX_CUBE_BIN"
echo "[KX-CUBE] Render check passed. Building isolated ISO."
bash -c "$(cat "$WORK/build")" scripts/cube-build.sh
