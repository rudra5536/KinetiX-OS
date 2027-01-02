
case "$2" in 112|113) ;; *) exit 2;; esac
echo "[KX87] Wayland ready for $2"
splash() {
    /run/kx-splash "/run/kx-$1.bmp" &
    sp=$!
    sleep 0.35
    kill -0 "$sp" 2>/dev/null || echo "[KX87] Splash unavailable"
}
stop_splash() {
    kill -KILL "$sp" 2>/dev/null || true
    wait "$sp" 2>/dev/null || true
}
splash "$2"
rc=0
if [ "$2" = 112 ]; then
    echo "[KX87] Opening Firefox"
    dbus-run-session -- firefox --no-remote --profile "$HOME/firefox" about:blank || rc=$?
else
    echo "[KX87] Opening Freedoom"
    chocolate-doom -iwad /usr/share/doom/freedoom1.wad -fullscreen -nosound || rc=$?
fi
echo "[KX87] App exit $rc"
stop_splash
splash return
sleep 0.35
stop_splash
exit "$rc"
