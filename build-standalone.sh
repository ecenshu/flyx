#!/bin/bash
# Build the single-file flyx-standalone executable (Windows, MSVC + Ninja).
# Usage (gitbash): ./build-standalone.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

# Locate Visual Studio via vswhere (run through a batch file to avoid quoting issues).
TMP_BAT="$(mktemp /tmp/flyx-build.XXXXXX.bat)"
cat > "$TMP_BAT" <<'BATCH'
@echo off
setlocal
set "VS_INSTALL="
for /f "delims=" %%i in ('"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath') do set "VS_INSTALL=%%i"
if "%VS_INSTALL%"=="" (
  echo Could not locate Visual Studio via vswhere. 1>&2
  exit /b 1
)
echo %VS_INSTALL%
BATCH

VS_INSTALL="$(cmd //c "$TMP_BAT" 2>/dev/null | tr -d '\r' | grep -v '^$' | tail -n 1)"
rm -f "$TMP_BAT"
if [ -z "$VS_INSTALL" ]; then
  echo "Could not locate Visual Studio via vswhere." >&2
  exit 1
fi

VCVARSALL="$VS_INSTALL/VC/Auxiliary/Build/vcvarsall.bat"
if [ ! -f "$VCVARSALL" ]; then
  echo "vcvarsall.bat not found at: $VCVARSALL" >&2
  exit 1
fi

# vcvarsall must run under cmd.exe; it sets the environment for the rest of the line.
cat > "$TMP_BAT" <<BATCH
@echo off
"$VCVARSALL" x64 && cmake --preset dev-windows -DFLYX_STANDALONE_EXE=ON && cmake --build --preset dev-windows --target flyx-standalone
BATCH

cmd //c "$TMP_BAT"
rm -f "$TMP_BAT"

echo
echo "Built: $USERPROFILE/flyx-build/bin/flyx-standalone.exe"