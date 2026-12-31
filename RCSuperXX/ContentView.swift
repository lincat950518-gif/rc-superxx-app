import SwiftUI
import WebKit

/// ESP32 熱點網頁位址。要改 IP 就改這一行。
let esp32URL = URL(string: "http://192.168.3.1")!

struct ContentView: View {
    @State private var isOffline = false
    @State private var reloadToken = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            WebView(url: esp32URL, isOffline: $isOffline, reloadToken: reloadToken)
                .ignoresSafeArea(edges: .bottom)

            if isOffline {
                offlineView
            }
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
