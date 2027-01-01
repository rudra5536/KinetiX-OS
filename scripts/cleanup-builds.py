#!/usr/bin/env python3

from pathlib import Path
import shutil

root = Path(__file__).resolve().parent.parent
builds = root / "builds"

latest = (builds / "latest.iso").resolve(strict=True)

files = sorted(
    [
        p for p in builds.glob("KinetiX-Dev-*.iso")
        if p.is_file() and not p.is_symlink()
    ],
    key=lambda p: p.stat().st_mtime,
    reverse=True
)

keep = set(files[:3])
keep.add(latest)

remove = [p for p in files if p not in keep]

print("\n=== KINETIX BUILD CLEANUP ===")

print("\nProtected builds:")
for p in sorted(keep):
    print(" KEEP", p.name)

print("\nOld builds:")
for p in remove:
    print(" REMOVE", p.name)

size = sum(p.stat().st_size for p in remove)

print(f"\nRecoverable: {size / 1024**3:.2f} GiB")

if not remove:
    print("Nothing to clean.")
    raise SystemExit

if input("\nType CLEAN to delete listed old builds: ") != "CLEAN":
    print("Cancelled.")
    raise SystemExit

for p in remove:
    p.unlink()

print("\nCleanup completed.")
print(f"Free space: {shutil.disk_usage(root).free / 1024**3:.2f} GiB")
