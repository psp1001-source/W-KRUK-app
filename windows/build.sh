#!/usr/bin/env bash
# Builds dist/W.KRUK-Marki-Setup.exe (works on Linux, macOS or Windows with NSIS installed).
set -euo pipefail
cd "$(dirname "$0")"
npx electron-builder --win dir --x64
makensis -V2 installer/installer.nsi
cp dist/W.KRUK-Marki-Setup.exe ./W.KRUK-Marki-Setup.exe
# update.json tells installed apps which version is newest (read by updater.js).
node -e '
const fs = require("fs"), crypto = require("crypto");
const exe = fs.readFileSync("W.KRUK-Marki-Setup.exe");
const version = require("./package.json").version;
fs.writeFileSync("update.json", JSON.stringify({
  version,
  sha256: crypto.createHash("sha256").update(exe).digest("hex"),
  size: exe.length,
}, null, 2) + "\n");
'
cat update.json
ls -lh W.KRUK-Marki-Setup.exe
