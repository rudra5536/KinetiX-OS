# KinetiX 3D • Velocity 0.3.2
Extract this folder at the top level of KinetiX-OS. Run from the repository root.

    bash kx-cube/test.sh build
    bash kx-cube/test.sh run

Requires the existing 0.3.2 Docker image, graphics.sfs with checksum, scripts/build-032.sh and scripts/run-032.sh and an x86-64 Linux GCC toolchain. The build derives temporary scripts, installs a shortcut and launch handler in the staged initramfs only, and creates a separate ISO in builds/cube. Run mode reuses port 6082 and QEMU snapshot protection. Stop any other 6082 session first. Keep the forwarded port private. Never commit VM writes during a test.

After signing in or entering Guest mode, wait for graphics diagnostics to finish, close any menus, click the console and press F8. Esc, the Return button or F8 exits the viewer. Returning restarts the QML shell and may bring up the login screen. Only use from an idle session. Diagnostics are in builds/cube/boot.log. The launcher must propagate Qt.exit(112) through account.py. If F8 prints a request but the session does not dispatch it, check the wrapper return code. If Qt or Mesa fails, run your original scripts/run-032.sh after stopping this instance.

The native binary uses the OpenGL compatibility profile on an EGL pbuffer with a depth buffer. It publishes two alternating 400x400 BMP buffers under the graphics runtime's temporary directory, keeping the framebuffer under Qt's control. Render FPS measures the native frame loop including readback and file publication, capped at 24. The software viewer polls at 40 ms intervals. Neither metric measures display refresh or streamed VNC fps. No performance HUD is enabled outside the viewer.

Only the isolated test viewer enables local QML file reads. The renderer runs as uid 1000 after switching to the graphics filesystem. No server is added. The first test is a functional demo, not a benchmark or GPU acceleration.
