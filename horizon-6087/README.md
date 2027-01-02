# KinetiX Horizon 6087

Run from the KinetiX-OS project root. Stop the previous VM first.

    bash horizon-6087/build.sh && bash horizon-6087/run.sh

Open private port 6087 at /vnc.html. Sign in as Guest. Press F6 or select the globe. Close Firefox. Check that Qt restarts and sign in again if prompted. Open Library, Freedoom, Play. Start a new game. Quit through the in-game menu. Repeat each test to check display reacquisition.

This diskless preview stages a new ISO in the temporary build directory. Rebuild 6086 first if its ISO or checksum has disappeared. Uses the snapshot of your UI and game catalog inside 6086. Newer local source changes are not automatically included. The 6086 ISO is never modified. The builder expects the previously generated cover, hero, logo and licenses in system/native-apps/freedoom or the prior artwork script and temporary WAD. It requires Python with venv, Pillow, gcc, cpio, gzip and xorriso.

The 6086 supervisor starts only on requests 112 and 113. No automatic app timeout. Other game launches use the existing console launch paths with a transition in Qt. A small SDL2 helper shows the mark and KinetiX Sans caption while the Weston kiosk session starts an app. Short blank intervals can remain when display ownership changes. The console may return to login. This ISO has no attached persistent disks. Quit Firefox before leaving the VM. Browser sandbox support is unverified. Use test pages only. Audio is off. The game requests 800x600 on Virtual-1. Hardware acceleration settings are unchanged.

    source scripts/build-env.sh
    tail -n 100 -F "$KX_BUILD/horizon-6087/boot.log"

To revert, stop 6087 with Ctrl+C and run bash horizon-6086/run-input.sh.
