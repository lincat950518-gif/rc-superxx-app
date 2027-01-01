#!/bin/sh
# v1.3 雙保險圖示產生：
# 1) Asset catalog：把三張圖示的全部尺寸 PNG 填進
#    Assets.xcassets/{AppIcon,AppIconPink,AppIconBlack}.appiconset/
#    （Contents.json 傳統多尺寸，檔名 icon-120/180/152/167/1024.png），
#    actool 編成 Assets.car 並產生 CFBundleIconName 宣告。
# 2) Loose PNG：同時在 RCSuperXX/ 產生 LooseAppIcon*.png，
#    複製進 .app 根目錄，Info.plist CFBundleIconFiles 指向這些檔案。
#    loose 檔名加 Loose 前綴，避免與 actool 自己輸出的
#    AppIcon60x60@2x.png 等同名造成 Multiple commands produce 衝突。
# 在 preGenCommand（XcodeGen 掃描 sources 前）執行，pre-build 再跑一次備援，
# 確保 actool 執行前 appiconset 內已有全部尺寸 PNG。
set -eu
cd "$(dirname "$0")/.."

# 主圖示：使用者照片
base64 -D -i Tools/app_icon.b64 -o RCSuperXX/LooseAppIcon1024.png
# 替代圖示：粉紅 RC / 黑底 RC（Swift 產生 AppIconPink1024.png / AppIconBlack1024.png）
env -u SDKROOT -u PLATFORM_NAME swift Tools/make_alternate_icons.swift
cp RCSuperXX/AppIconPink1024.png RCSuperXX/LooseAppIconPink1024.png
cp RCSuperXX/AppIconBlack1024.png RCSuperXX/LooseAppIconBlack1024.png

for name in AppIcon AppIconPink AppIconBlack; do
  src="RCSuperXX/Loose${name}1024.png"
  # loose PNG 各尺寸
  sips -z 120 120 "$src" --out "RCSuperXX/Loose${name}60x60@2x.png" >/dev/null
  sips -z 180 180 "$src" --out "RCSuperXX/Loose${name}60x60@3x.png" >/dev/null
  sips -z 152 152 "$src" --out "RCSuperXX/Loose${name}76x76@2x.png" >/dev/null
  sips -z 167 167 "$src" --out "RCSuperXX/Loose${name}83.5x83.5@2x.png" >/dev/null
  # asset catalog appiconset 各尺寸（檔名對應 Contents.json）
  set_dir="RCSuperXX/Assets.xcassets/${name}.appiconset"
  mkdir -p "$set_dir"
  cp "$src" "$set_dir/icon-1024.png"
  sips -z 120 120 "$src" --out "$set_dir/icon-120.png" >/dev/null
  sips -z 180 180 "$src" --out "$set_dir/icon-180.png" >/dev/null
  sips -z 152 152 "$src" --out "$set_dir/icon-152.png" >/dev/null
  sips -z 167 167 "$src" --out "$set_dir/icon-167.png" >/dev/null
  ls -l "$set_dir"
done
ls -l RCSuperXX/LooseAppIcon*.png
