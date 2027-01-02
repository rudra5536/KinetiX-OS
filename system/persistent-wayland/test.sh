#!/usr/bin/env bash
set -euo pipefail

echo "======================================"
echo " KINETIX OS v0.3.5"
echo " PERSISTENT WAYLAND"
echo "======================================"

export HOME=/tmp/player
export XDG_RUNTIME_DIR=/tmp/kx-runtime
export WAYLAND_DISPLAY=wayland-0
export QT_QPA_PLATFORM=wayland
export QT_QUICK_BACKEND=software
export SDL_VIDEODRIVER=wayland
export SDL_AUDIODRIVER=dummy

mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

QML=/usr/lib64/qt6/bin/qml

echo
echo "=== QT RUNTIME ==="

rpm -q qt6-qtbase qt6-qtdeclarative qt6-qtwayland

ls -lh /usr/lib64/qt6/plugins/platforms/

echo
echo "=== STARTING WESTON ==="

weston \
    --backend=headless \
    --renderer=pixman \
    --shell=kiosk-shell.so \
    --width=1280 \
    --height=720 \
    --socket="$WAYLAND_DISPLAY" \
    --idle-time=0 \
    --no-config \
    --log=/tmp/weston.log &

WESTON_PID=$!
UI_PID=""
GAME_PID=""

cleanup() {
    for pid in "$GAME_PID" "$UI_PID" "$WESTON_PID"; do
        if [ -n "$pid" ]; then
            kill "$pid" 2>/dev/null || true
        fi
    done
}

trap cleanup EXIT

for i in $(seq 1 100); do
    if wayland-info >/tmp/wayland.log 2>&1; then
        break
    fi
    sleep 0.1
done

if ! wayland-info >/dev/null 2>&1; then
    cat /tmp/weston.log
    exit 1
fi

echo "WESTON ONLINE"
echo "Weston PID: $WESTON_PID"

cat > /tmp/Test.qml <<'QML'
import QtQuick

Window {
    width: 1280
    height: 720
    visible: true
    color: "#0B1018"
    title: "KinetiX"

    Text {
        anchors.centerIn: parent
        text: "KinetiX"
        color: "white"
        font.pixelSize: 48
        font.bold: true
    }

    property bool reported: false

    onFrameSwapped: {
        if (!reported) {
            reported = true
            console.log("KX35_FIRST_FRAME")
        }
    }
}
QML

echo
echo "=== STARTING QT WAYLAND CLIENT ==="

"$QML" /tmp/Test.qml >/tmp/qt.log 2>&1 &
UI_PID=$!

for i in $(seq 1 150); do
    if grep -q KX35_FIRST_FRAME /tmp/qt.log; then
        break
    fi

    if ! kill -0 "$UI_PID" 2>/dev/null; then
        cat /tmp/qt.log
        exit 1
    fi

    sleep 0.1
done

cat /tmp/qt.log

grep -q KX35_FIRST_FRAME /tmp/qt.log

echo "QT WAYLAND: PASS"
echo "Interface PID: $UI_PID"

echo
echo "=== TESTING FREEDOOM ==="

for round in 1 2; do

    echo "Launch $round"

    WAYLAND_DEBUG=client chocolate-doom \
        -iwad /usr/share/doom/freedoom1.wad \
        -fullscreen \
        -nosound \
        -warp 1 1 \
        >"/tmp/doom-$round.log" 2>&1 &

    GAME_PID=$!

    for i in $(seq 1 200); do
        if grep -Eq 'wl_surface[@#][0-9]+\.attach\(wl_buffer' \
            "/tmp/doom-$round.log"; then
            break
        fi

        if ! kill -0 "$GAME_PID" 2>/dev/null; then
            break
        fi

        sleep 0.1
    done

    if ! grep -Eq 'wl_surface[@#][0-9]+\.attach\(wl_buffer' \
        "/tmp/doom-$round.log"; then
        tail -40 "/tmp/doom-$round.log"
        exit 1
    fi

    echo "FREEDOOM FRAME BUFFER ATTACHED"

    kill -0 "$WESTON_PID"
    kill -0 "$UI_PID"

    echo "COMPOSITOR STILL RUNNING"
    echo "QT INTERFACE STILL RUNNING"

    kill -TERM "$GAME_PID" 2>/dev/null || true

    for i in $(seq 1 30); do
        kill -0 "$GAME_PID" 2>/dev/null || break
        sleep 0.1
    done

    kill -KILL "$GAME_PID" 2>/dev/null || true
    wait "$GAME_PID" 2>/dev/null || true
    GAME_PID=""

    sleep 1

    kill -0 "$WESTON_PID"
    kill -0 "$UI_PID"

    wayland-info >/dev/null

    echo "SESSION SURVIVED GAME EXIT"
done

echo
echo "======================================"
echo " PERSISTENT WAYLAND SMOKE TEST PASSED"
echo "======================================"

echo "Weston PID: $WESTON_PID"
echo "Interface PID: $UI_PID"
echo "Game launches: 2"
echo "Compositor restarts: 0"
echo "Interface restarts: 0"
