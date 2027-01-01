# RC SuperXX iOS App（未簽名 IPA）

全螢幕 WKWebView 載入 ESP32 控制網頁 `http://192.168.3.1`，
介面由 ESP32 網頁提供（黑底粉紅、底部六分頁）。
用 GitHub Actions macOS runner 編譯出**未簽名** IPA，簽名安裝自己處理。

## 下載 IPA

1. 打開這個 repo 的 **Actions** 分頁，點最新一筆「Build unsigned IPA」。
2. 等它變綠勾，在頁面下方 **Artifacts** 下載 `RCSuperXX-unsigned-ipa`。
3. 解壓後得到 `RCSuperXX-unsigned.ipa`。

手動重新編譯：Actions → Build unsigned IPA → **Run workflow**。

## 自己簽名安裝（概念步驟）

未簽名 IPA 不能直接裝，要用自己的 Apple ID 簽名，常見工具：

- **AltStore**：電腦裝 AltServer，手機裝 AltStore，用自己的 Apple ID
  簽名安裝這個 IPA。
- **Sideloadly**：電腦接手機，拖入 IPA，輸入 Apple ID 簽名安裝。

注意：免費 Apple ID 簽名 **7 天過期**，過期要重新簽名安裝；
付費開發者帳號簽名有效期較長。第一次開啟若跳「未受信任的開發者」，
到 iPhone「設定 → 一般 → VPN 與裝置管理」信任自己的 Apple ID。

## 使用方式

1. iPhone 先連 Wi-Fi 熱點 **RC SuperXX-7E57**（ESP32 的熱點）。
2. 打開 App，會自動載入 `http://192.168.3.1` 控制介面。
3. 第一次會跳「本機網路」權限詢問，按允許。
4. 連不上時會顯示離線頁，按「前往 Wi-Fi 設定」連上熱點，
   回到 App 會自動重新連線；也可以手動按「重新連線」或下拉重新整理。

登入 cookie 會保留，登入一次後不用每次重打密碼（除非 ESP32 重開或登出）。

## 更換 App 圖示

App 內建三張圖示可切換：**我的照片**（預設主圖示）、**粉紅 RC**、**黑底 RC**。

1. 打開 App，點右上角的小按鈕（照片圖示）。
2. 選想要的圖示；切換時 iOS 會跳系統提示，按確認後桌面圖示就會更換。
3. 想換回照片圖示，選「我的照片（預設）」或按「復原預設圖示」。

iOS 只允許切換事先打包進 App 的圖示，不能直接從相簿選照片當圖示；
想換成別張照片，要把新照片放進
`RCSuperXX/Assets.xcassets/AppIcon.appiconset/icon-1024.png`
（1024×1024 PNG）後重新編譯。粉紅／黑底兩張替代圖示由
`Tools/make_alternate_icons.swift` 在編譯時自動產生，不用手動上傳。
圖示採標準 asset catalog 打包（三個 appiconset 補齊全部 iOS 尺寸、無 alpha），由 actool 產生 Assets.car 與宣告；編譯時會驗證三張圖示都在且對應正確。

## 改 IP / 熱點名稱

- IP：改 `RCSuperXX/ContentView.swift` 第一行的 `esp32URL`。
- 離線頁熱點名稱：同檔案 `offlineView` 的文字。
- 改完 push 到 main 就會自動重新編譯，或在 Actions 手動 Run workflow。

## 專案結構

- `project.yml`：XcodeGen 專案描述（Bundle ID `com.lincat.rcsuperxx2`，iOS 15+）
- `RCSuperXX/`：SwiftUI App 原始碼、Info.plist、圖示 asset
- `Tools/make_icon.swift`：產生 1024 圖示（黑底粉紅 RC，備用）
- `Tools/make_alternate_icons.swift`：編譯時產生粉紅／黑底兩張替代圖示
- `.github/workflows/build-ipa.yml`：macos-15-intel 編譯未簽名 IPA 並上傳 artifact

本 App 不含任何密碼；管理者與遠端查看密碼只存在 ESP32 與使用者手上。

## 啟動動畫

App 開啟時先顯示約 1.35 秒啟動動畫（黑底、RC SuperXX 標誌淡入縮放＋粉紅進度掃光），
WebView 同時在背景預載 ESP32 網頁，動畫結束平滑淡出進入介面。

啟動動畫有三種可選（右上角按鈕選單 →「啟動動畫」）：
**影片動畫**（預設，播放內建影片約 3 秒，點一下可跳過）、
**RC 標誌動畫**（約 1.35 秒）與
**跳舞影片動畫**（直式影片整支播完約 12.6 秒，點一下可跳過）。
選擇會記住，下次開啟用選的那個。
影片以 base64 放在 `Tools/launch_video.b64` 與 `Tools/launch_video2.b64`，
編譯時解碼成 `launch.mp4`、`launch2.mp4` 打包進 App。
