#!/usr/bin/env bash

export KX_WORKSPACE="/workspaces/KinetiX-OS"

export KX_TEMP="/tmp/kinetix-$(id -u)"
export KX_BUILD="$KX_TEMP/builds"
export KX_CACHE="$KX_TEMP/cache"
export KX_RUNTIME="$KX_TEMP/runtime"
export KX_EXTRACT="$KX_TEMP/extract"

mkdir -p \
    "$KX_TEMP" \
    "$KX_BUILD" \
    "$KX_CACHE" \
    "$KX_RUNTIME" \
    "$KX_EXTRACT"

chmod 700 "$KX_TEMP"

export TMPDIR="$KX_TEMP"
export TEMP="$KX_TEMP"
export TMP="$KX_TEMP"

echo "======================================"
echo " KINETIX BUILD ENVIRONMENT"
echo "======================================"

echo "Workspace: $KX_WORKSPACE"
echo "Build directory: $KX_BUILD"

echo
echo "Persistent storage"
df -h "$KX_WORKSPACE"

echo
echo "Temporary storage"
df -h "$KX_TEMP"

echo
echo "BUILD ENVIRONMENT READY"
