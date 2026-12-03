#!/usr/bin/env bash
# Builds dist/W.KRUK-Marki-Setup.exe (works on Linux, macOS or Windows with NSIS installed).
set -euo pipefail
cd "$(dirname "$0")"
npx electron-builder --win dir --x64
makensis -V2 installer/installer.nsi
cp dist/W.KRUK-Marki-Setup.exe ./W.KRUK-Marki-Setup.exe
ls -lh W.KRUK-Marki-Setup.exe
