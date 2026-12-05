#!/bin/bash
# Build the single-file flyx-standalone executable (Windows, MSVC + Ninja).
# Usage (gitbash): ./build-standalone.sh
#
# Visual Studio is found the way basalt's build.sh does it: the MSVC toolset and the
# Windows SDK are located by scanning the standard Visual Studio and Windows Kits
# installs. vcvarsall is not required: the script sets the minimal native environment
# CMake, cl and nvcc need.
#
# The toolchain directories go on the PATH in the shell's own POSIX form (cygpath -u).
# MSYS converts the PATH to Windows style for the native MSVC/CUDA/Ninja children by
# itself, so nothing is converted here: a Windows-style PATH fed back through env is
# mangled (every "C:\" entry comes out as "C;D:\"), which is why basalt's cygpath -w
# form is not used.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

# The MSVC toolset: the newest one under the standard Visual Studio installs.
find_vc_dir() {
    local msvc_dir="" base _ds
    for base in "C:/Program Files (x86)/Microsoft Visual Studio/2022" \
                "C:/Program Files/Microsoft Visual Studio/2022" \
                "C:/Program Files (x86)/Microsoft Visual Studio/18" \
                "C:/Program Files/Microsoft Visual Studio/18"; do
        if [ -d "$base" ]; then
            _ds=$(ls -d "$base"/*/VC/Tools/MSVC/*/bin/Hostx64/x64/cl.exe 2>/dev/null | sort -V || true)
            [ -n "$_ds" ] && msvc_dir=$(echo "$_ds" | tail -1)
            [ -n "$msvc_dir" ] && break
        fi
    done
    if [ -z "$msvc_dir" ]; then
        echo "build-standalone.sh: no MSVC toolset found (expected VS 2022 MSVC 14.44+ under the Visual Studio installs above; docs/building.md)" >&2
        return 1
    fi
    echo "${msvc_dir%/bin/Hostx64/x64/cl.exe}"
}

# The Windows SDK's x64 bin directory: the newest one under the standard kits.
find_sdk_bin() {
    local sdk_bin="" root _ds
    for root in "C:/Program Files (x86)/Windows Kits/10/bin" "C:/Program Files/Windows Kits/10/bin"; do
        if [ -d "$root" ]; then
            _ds=$(ls -d "$root"/*/x64/rc.exe 2>/dev/null | sort -V || true)
            [ -n "$_ds" ] && sdk_bin=$(echo "$_ds" | tail -1)
            [ -n "$sdk_bin" ] && break
        fi
    done
    if [ -z "$sdk_bin" ]; then
        echo "build-standalone.sh: no Windows SDK found (expected C:/Program Files (x86)/Windows Kits/10; docs/building.md)" >&2
        return 1
    fi
    dirname "$sdk_bin"
}

command -v cygpath >/dev/null 2>&1 || { echo "build-standalone.sh: cygpath needed for Windows PATH conversion (use Git Bash)" >&2; exit 2; }

VC_DIR=$(find_vc_dir)
VC_BIN_DIR="$VC_DIR/bin/Hostx64/x64"
SDK_BIN_DIR=$(find_sdk_bin)
SDK_DIR="${SDK_BIN_DIR%/bin/*/x64}"
SDK_VER=$(basename "$(dirname "$SDK_BIN_DIR")")
SDK_INCLUDE_DIR="$SDK_DIR/Include/$SDK_VER"
SDK_LIB_DIR="$SDK_DIR/Lib/$SDK_VER"
VC_VERSION=$(basename "$VC_DIR")

# The toolchain first on the PATH, in POSIX form; MSYS hands the native children the
# Windows-style equivalent.
BUILD_PATH="$(cygpath -u "$VC_BIN_DIR"):$(cygpath -u "$SDK_BIN_DIR"):$PATH"

# The minimal native environment for CMake, cl, link, rc and nvcc (docs/building.md):
# vcvarsall sets more, but the build needs only this. cl/link/rc accept the forward
# slashes here.
export INCLUDE="$VC_DIR/include;$SDK_INCLUDE_DIR/ucrt;$SDK_INCLUDE_DIR/shared;$SDK_INCLUDE_DIR/um"
export LIB="$VC_DIR/lib/x64;$SDK_LIB_DIR/ucrt/x64;$SDK_LIB_DIR/um/x64"
export LIBPATH="$VC_DIR/lib/x64;$SDK_LIB_DIR/um/x64"
export WindowsSdkDir="$SDK_DIR"
export WindowsSDKVersion="$SDK_VER"
export VCToolsVersion="$VC_VERSION"
export VCToolsInstallDir="$VC_DIR/"
export CUDAHOSTCXX="$VC_BIN_DIR/cl.exe"
echo "vs: $(basename "$(dirname "$(dirname "$(dirname "$(dirname "$VC_DIR")")")")") (MSVC $VC_VERSION)"
echo "sdk: $SDK_VER"

# Ninja: the dev-windows preset's generator; CMake finds it on the PATH.
command -v ninja >/dev/null 2>&1 || { echo "build-standalone.sh: ninja not found in PATH (needed on Windows)" >&2; exit 2; }

# env(1) is a POSIX program: resolve cmake's absolute path rather than rely on a bare
# name in the PATH it sets (as basalt's build.sh does).
_cmake="$(command -v cmake)"

echo "configure: env PATH=<toolchain first> $_cmake --preset dev-windows -DFLYX_STANDALONE_EXE=ON"
env PATH="$BUILD_PATH" "$_cmake" --preset dev-windows -DFLYX_STANDALONE_EXE=ON
echo "build: env PATH=<toolchain first> $_cmake --build --preset dev-windows --target flyx-standalone"
env PATH="$BUILD_PATH" "$_cmake" --build --preset dev-windows --target flyx-standalone

echo
echo "Built: $USERPROFILE/flyx-build/bin/flyx-standalone.exe"