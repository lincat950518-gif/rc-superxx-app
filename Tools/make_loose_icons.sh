#!/bin/sh
# Generate loose PNG app icons (primary photo + pink/black alternates)
# into RCSuperXX/ so they are copied to the .app bundle root.
# Runs in preGenCommand (before XcodeGen scans sources) and again as a
# pre-build script as a backup. Does not rely on actool/Assets.car.
set -eu
cd "$(dirname "$0")/.."
base64 -D -i Tools/app_icon.b64 -o RCSuperXX/AppIcon1024.png
env -u SDKROOT -u PLATFORM_NAME swift Tools/make_alternate_icons.swift
for name in AppIcon AppIconPink AppIconBlack; do
  sips -z 120 120 "RCSuperXX/${name}1024.png" --out "RCSuperXX/${name}60x60@2x.png" >/dev/null
  sips -z 180 180 "RCSuperXX/${name}1024.png" --out "RCSuperXX/${name}60x60@3x.png" >/dev/null
  sips -z 152 152 "RCSuperXX/${name}1024.png" --out "RCSuperXX/${name}76x76@2x.png" >/dev/null
  sips -z 167 167 "RCSuperXX/${name}1024.png" --out "RCSuperXX/${name}83.5x83.5@2x.png" >/dev/null
done
ls -l RCSuperXX/AppIcon*.png
