#!/usr/bin/python3

import os
import subprocess
import json

ROOT = "/run/graphics"

env = {
    "PATH": "/usr/bin",
    "HOME": "/tmp",
    "XDG_RUNTIME_DIR": "/tmp/runtime",
    "XDG_CACHE_HOME": "/tmp/cache",
    "LIBGL_ALWAYS_SOFTWARE": "1",
    "EGL_PLATFORM": "surfaceless",
    "MESA_SHADER_CACHE_DISABLE": "true",
    "LP_NUM_THREADS": "2",
    "VK_DRIVER_FILES":
        "/usr/share/vulkan/icd.d/lvp_icd.x86_64.json"
}

def prepare_runtime():
    os.chroot(ROOT)
    os.chdir("/")
    os.setgroups([])
    os.setgid(1000)
    os.setuid(1000)

def diagnose(command):
    try:
        result = subprocess.run(
            command,
            env=env,
            preexec_fn=prepare_runtime,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            errors="replace",
            timeout=90
        )
        return result.stdout
    except Exception as exc:
        return str(exc)

print("[KX-GFX] Testing OpenGL", flush=True)

gl = diagnose(["/usr/bin/eglinfo", "-B"])

for line in gl.splitlines():
    if any(x in line for x in [
        "OpenGL core profile renderer",
        "OpenGL core profile version",
        "OpenGL ES profile version",
        "EGL vendor"
    ]):
        print("[KX-GFX]", line.strip(), flush=True)

print("[KX-GFX] Testing Vulkan", flush=True)

vk = diagnose(["/usr/bin/vulkaninfo", "--summary"])

for line in vk.splitlines():
    if any(x in line for x in [
        "deviceName",
        "deviceType",
        "driverName",
        "apiVersion"
    ]):
        print("[KX-GFX]", line.strip(), flush=True)

gl_ok = any(
    "renderer:" in line and "llvmpipe" in line.lower()
    for line in gl.splitlines()
)

vk_ok = any(
    "deviceName" in line and "llvmpipe" in line.lower()
    for line in vk.splitlines()
)

status = {
    "runtime": "0.3.2-dev",
    "opengl": gl_ok,
    "vulkan": vk_ok,
    "software_rendering": True
}

if not gl_ok:
    print("[KX-GFX] OpenGL error:", gl[-1000:])

if not vk_ok:
    print("[KX-GFX] Vulkan error:", vk[-1000:])

with open("/run/graphics-status.json", "w") as f:
    json.dump(status, f)

print("[KX-GFX] OpenGL:", "PASS" if gl_ok else "FAIL")
print("[KX-GFX] Vulkan:", "PASS" if vk_ok else "FAIL")

if gl_ok and vk_ok:
    print("[KX-GFX] GRAPHICS RUNTIME ONLINE")
else:
    print("[KX-GFX] Graphics diagnostics incomplete")
