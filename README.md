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
4. 連不上時會顯示離線頁，確認熱點連上後按「重新連線」；
   也可以下拉重新整理。

登入 cookie 會保留，登入一次後不用每次重打密碼（除非 ESP32 重開或登出）。

## 改 IP / 熱點名稱

- IP：改 `RCSuperXX/ContentView.swift` 第一行的 `esp32URL`。
- 離線頁熱點名稱：同檔案 `offlineView` 的文字。
- 改完 push 到 main 就會自動重新編譯，或在 Actions 手動 Run workflow。

## 專案結構

- `project.yml`：XcodeGen 專案描述（Bundle ID `com.lincat.rcsuperxx`，iOS 15+）
- `RCSuperXX/`：SwiftUI App 原始碼、Info.plist、圖示 asset
- `Tools/make_icon.swift`：CI 裡產生 1024 圖示（黑底粉紅 RC）
- `.github/workflows/build-ipa.yml`：macos-14 編譯未簽名 IPA 並上傳 artifact

本 App 不含任何密碼；管理者與遠端查看密碼只存在 ESP32 與使用者手上。
