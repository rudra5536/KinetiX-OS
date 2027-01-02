# KinetiX 6088 · Game menu preview

Unzip at the KinetiX-OS root. Requires the existing horizon-6087/patch.py, scripts/build-env.sh and verified 6087 native.iso with its checksum. If /tmp was cleared, restore the previous build chain first. Run one preview at a time for CPU headroom.

    bash horizon-6088/build.sh && bash horizon-6088/run.sh

Open private port 6088 at /vnc.html?autoconnect=true&path=websockify. Keep the browser tab focused. A small Home prompt indicates that a managed session is active. This build uses a second virtual serial port and a browser-side overlay. No changes to the original ISO or player disks. Keep both the VNC and web ports private. Do not publicly expose the launcher.

## Controls

Home or Guide / Start (if the browser exposes them) toggles the overlay. Arrow keys or D-pad navigate. Enter or south face button selects. Escape or east face button goes back. A mouse can also select actions. Start is reserved inside managed games. Hold Ctrl+Alt+Q continuously for three seconds with the viewer focused to force exit. Release before the bar fills or leave the tab to cancel. Avoid AltGr. Operating systems or browser shortcuts can intercept keys.

The overlay sends requests to a guest supervisor. Pause suspends the foreground launch group including its private Weston session for native apps. Resume continues it. This can disrupt multiplayer sessions. Exit sends SIGTERM to the launch group. Force exit uses SIGKILL and can lose unsaved data. Neither is an in-game save. Games that detach into another process group may need additional handling. The control channel requires a responsive VM. A full VM hang needs a restart.

Screenshot saves the VNC canvas PNG to the local browser's Downloads. The performance monitor starts off and samples overall guest CPU and used RAM every second. No FPS estimate. Fit to window and left stick deadzone affect this browser session. Deadzone adjustment needs the previous system/input/gamepad.js mapping. The optional kx-gap/guard.js is reused when available. Settings and screenshots do not persist in the guest. The UI is for this noVNC preview only. Closing apps may return to the guest login.

## Smoke test

Launch Freedoom. Wait for the Home prompt. Pause, move the selection, try a screenshot, enable the monitor, resume. Save or use a disposable session. Verify Exit now returns to KinetiX. Reopen, hold the emergency chord for one second and release, then try three seconds. Check the console remains accessible. Repeat with Sunfish, an installed retro game, and Firefox.

    source scripts/build-env.sh
    tail -n 100 -F "$KX_BUILD/horizon-6088/boot.log"

Look for [KX88] Watching and the pause, resume, exit, force and Session ended markers. If the prompt never appears check serial device errors. Stop 6088 with Ctrl+C. To roll back run bash horizon-6087/run.sh.
