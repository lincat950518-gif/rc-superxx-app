#!/bin/sh
# v1.4 標準完整版圖示產生（只走 asset catalog，零手寫宣告、無 loose PNG）：
# 三個 appiconset 補齊全部 iOS 尺寸
# （iPhone 20/29/40/60、iPad 20/29/40/76/83.5、1024 marketing），
# 全部 PNG 無 alpha（flatten）、sRGB、非 interlaced，
# 由 actool 編成 Assets.car 並自行產生 CFBundleIcons 宣告。
# 在 preGenCommand（XcodeGen 掃描 sources 前）執行，pre-build 再跑一次備援，
# 確保 actool 執行前 appiconset 內已有全部尺寸 PNG。
set -eu
cd "$(dirname "$0")/.."
mkdir -p Tools/generated

# 清掉舊版 loose PNG 與手動上傳的未引用 PNG，避免被當 resource 或干擾 actool
rm -f RCSuperXX/LooseAppIcon*.png RCSuperXX/AppIcon*.png
for name in AppIcon AppIconPink AppIconBlack; do
  rm -f "RCSuperXX/Assets.xcassets/${name}.appiconset"/*.png
done

# 主圖示來源：使用者照片（base64）；替代圖示：粉紅 RC / 黑底 RC（Swift 產生）
base64 -D -i Tools/app_icon.b64 -o Tools/generated/photo-1024.png
env -u SDKROOT -u PLATFORM_NAME swift Tools/make_alternate_icons.swift

# flatten 去 alpha：照片白底、粉紅/黑底黑底
env -u SDKROOT -u PLATFORM_NAME swift Tools/flatten_png.swift \
  Tools/generated/photo-1024.png Tools/generated/AppIcon-1024.png white
env -u SDKROOT -u PLATFORM_NAME swift Tools/flatten_png.swift \
  Tools/generated/AppIconPink1024.png Tools/generated/AppIconPink-1024.png black
env -u SDKROOT -u PLATFORM_NAME swift Tools/flatten_png.swift \
  Tools/generated/AppIconBlack1024.png Tools/generated/AppIconBlack-1024.png black

for name in AppIcon AppIconPink AppIconBlack; do
  src="Tools/generated/${name}-1024.png"
  set_dir="RCSuperXX/Assets.xcassets/${name}.appiconset"
  mkdir -p "$set_dir"
  cp "$src" "$set_dir/icon-1024.png"
  for px in 20 29 40 58 60 76 80 87 120 152 167 180; do
    sips -z "$px" "$px" "$src" --out "$set_dir/icon-${px}.png" >/dev/null
  done
  # 驗證每張尺寸正確且無 alpha
  for px in 20 29 40 58 60 76 80 87 120 152 167 180 1024; do
    f="$set_dir/icon-${px}.png"
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    a=$(sips -g hasAlpha "$f" | awk '/hasAlpha/{print $2}')
    if [ "$w" != "$px" ] || [ "$a" != "no" ]; then
      echo "::error::ICONVERIFY $f width=$w expected=$px hasAlpha=$a"
      exit 1
    fi
  done
  echo "::notice::ICONVERIFY ${name}.appiconset complete sizes, no alpha"
  ls -l "$set_dir"
done
