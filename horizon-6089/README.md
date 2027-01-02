# KinetiX 6089 preview

From the project root, stop the running test VM, then run

    bash horizon-6089/build.sh && bash horizon-6089/run.sh

Requires the 6088 menu.iso, its .sha256 and titles.json, the 6087 patch helper, the 6088 menu script and the original project assets. If /tmp has been cleared, rebuild earlier images first. Open private port 6089. The root address redirects to the viewer. Keep VNC port 5909 private too.

The old kx-gap.js is excluded. The short cyan line only changes opacity. It does not indicate a percentage. The browser overlay still depends on a blank-frame heuristic with a 45 second limit. Entirely black scenes can trigger it. The preview does not eliminate compositor handoff time or replace in-game loading screens.

Test with Guest first. Launch Freedoom, exit via its menu, then try the viewer menu's Exit command. You should return to Library. Launch Firefox from Home and close it to return to Home. Game details resolve to Library. Selection, scroll offsets, save data and login across reboot are not persisted. The Qt console is relaunched. The supervisor checks the UI launch record against the exit code and consumes it on return. The UI remembers the active profile for that launch only. This is a development VM, not a security boundary or a Firebase authentication mechanism. Missing or mismatched records should leave the profile picker in place. Keep the diskless preview on test accounts.

    source scripts/build-env.sh
    grep -Ei 'KX89|KX88|Main.qml|BootState|error' "$KX_BUILD/horizon-6089/boot.log" | tail -45

To revert stop the VM with Ctrl+C and run bash horizon-6088/run.sh.
