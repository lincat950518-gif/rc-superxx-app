import SwiftUI
import WebKit

/// ESP32 熱點網頁位址。要改 IP 就改這一行。
let esp32URL = URL(string: "http://192.168.3.1")!

struct ContentView: View {
    @State private var isOffline = false
    @State private var reloadToken = 0
    @State private var showIconPicker = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            WebView(url: esp32URL, isOffline: $isOffline, reloadToken: reloadToken)
                .ignoresSafeArea(edges: .bottom)

            if isOffline {
                offlineView
            }

            // 圖示切換小按鈕（右上角，不擋主要操作）
            Button {
                showIconPicker = true
            } label: {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Color(red: 1.0, green: 0.18, blue: 0.55))
                    .frame(width: 40, height: 40)
                    .background(Color.black.opacity(0.55))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
            }
            .padding(.top, 8)
            .padding(.trailing, 12)
            .accessibilityLabel("更換 App 圖示")
        }
        .sheet(isPresented: $showIconPicker) {
            IconPickerView()
        }
    }

    private var offlineView: some View {
        VStack(spacing: 18) {
            Text("RC SuperXX")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .italic()
                .foregroundColor(Color(red: 1.0, green: 0.18, blue: 0.55))

            Text("連不上 ESP32")
                .font(.title2.bold())
                .foregroundColor(.white)

            Text("請先到 iPhone「設定 → Wi-Fi」\n連上 ESP32 熱點 RC SuperXX-7E57\n再回來按重新連線。")
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)

            Button {
                isOffline = false
                reloadToken += 1
            } label: {
                Text("重新連線")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 14)
                    .background(Color(red: 1.0, green: 0.18, blue: 0.55))
                    .cornerRadius(14)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

/// App 圖示切換：內建三張（我的照片＝主圖示、粉紅 RC、黑底 RC），
/// 用 iOS alternate app icons 切換；「復原預設」回到主圖示（照片）。
struct IconPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName
    @State private var errorMessage: String?

    private let pink = Color(red: 1.0, green: 0.18, blue: 0.55)

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("選擇 App 圖示")) {
                    iconRow(name: nil, title: "我的照片（預設）",
                            systemImage: "person.crop.square.fill",
                            swatchText: nil, swatchColor: .gray)
                    iconRow(name: "AppIconPink", title: "粉紅 RC",
                            systemImage: nil,
                            swatchText: "RC", swatchColor: pink)
                    iconRow(name: "AppIconBlack", title: "黑底 RC",
                            systemImage: nil,
                            swatchText: "RC", swatchColor: .white)
                }

                Section {
                    Button(role: .destructive) {
                        setIcon(nil)
                    } label: {
                        Label("復原預設圖示", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(currentIcon == nil)
                } footer: {
                    Text("切換時 iOS 會跳出系統提示，按確認後桌面圖示就會更換。")
                }
            }
            .navigationTitle("App 圖示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .alert("無法更換圖示", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func iconRow(name: String?, title: String,
                         systemImage: String?,
                         swatchText: String?, swatchColor: Color) -> some View {
        Button {
            setIcon(name)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black)
                        .frame(width: 52, height: 52)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(pink, lineWidth: 2))
                    if let systemImage = systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: 24))
                            .foregroundColor(.white)
                    } else if let swatchText = swatchText {
                        Text(swatchText)
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundColor(swatchColor)
                    }
                }

                Text(title)
                    .foregroundColor(.primary)

                Spacer()

                if currentIcon == name {
                    Image(systemName: "checkmark")
                        .font(.body.bold())
                        .foregroundColor(pink)
                }
            }
        }
    }

    private func setIcon(_ name: String?) {
        guard UIApplication.shared.supportsAlternateIcons else {
            errorMessage = "這台裝置不支援更換 App 圖示。"
            return
        }
        guard currentIcon != name else { return }
        UIApplication.shared.setAlternateIconName(name) { error in
            DispatchQueue.main.async {
                if let error = error {
                    errorMessage = "更換失敗：\(error.localizedDescription)"
                } else {
                    currentIcon = name
                }
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    let url: URL
    @Binding var isOffline: Bool
    var reloadToken: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(isOffline: $isOffline)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // 預設 data store：登入 cookie 與 DOM storage 會保留
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.allowsBackForwardNavigationGestures = true

        // 下拉重新整理
        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 1.0, green: 0.18, blue: 0.55, alpha: 1)
        refresh.addTarget(context.coordinator,
                          action: #selector(Coordinator.handleRefresh(_:)),
                          for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        context.coordinator.webView = webView

        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            webView.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isOffline: Bool
        weak var webView: WKWebView?
        var lastReloadToken = 0

        init(isOffline: Binding<Bool>) {
            _isOffline = isOffline
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            webView?.reload()
            sender.endRefreshing()
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isOffline = false
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            // 使用者取消載入不算離線
            if (error as NSError).code != NSURLErrorCancelled {
                isOffline = true
            }
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled {
                isOffline = true
            }
        }
    }
}
