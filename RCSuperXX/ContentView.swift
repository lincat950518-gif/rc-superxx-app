import SwiftUI
import WebKit
import AVFoundation

/// ESP32 熱點網頁位址。要改 IP 就改這一行。
let esp32URL = URL(string: "http://192.168.3.1")!

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var isOffline = false
    @State private var reloadToken = 0
    @State private var showIconPicker = false
    @State private var showSplash = true
    @AppStorage("splashStyle") private var splashStyle = "video"  // video=影片動畫（預設）、logo=RC 標誌動畫、dance=跳舞影片動畫

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            // WebView 在啟動動畫期間就背景預載，不等動畫結束
            WebView(url: esp32URL, isOffline: $isOffline, reloadToken: reloadToken,
                    onConnectionTimeout: { dismissSplash() })
                .ignoresSafeArea(edges: .bottom)

            if isOffline && !showSplash {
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
            .opacity(showSplash ? 0 : 1)

            if showSplash {
                Group {
                    if splashStyle == "video" {
                        VideoSplashView(onFinish: dismissSplash)
                    } else if splashStyle == "dance" {
                        DanceSplashView(onFinish: dismissSplash)
                    } else {
                        SplashView()
                    }
                }
                .transition(.opacity)
                .zIndex(10)
                .onTapGesture { dismissSplash() }  // 點一下跳過
            }
        }
        .onAppear {
            // 影片動畫約 3 秒、標誌動畫約 1.35 秒後平滑淡出；
            // 跳舞影片整支播完（約 12.6 秒）由播放結束通知淡出，這裡只設 14 秒保險上限
            let duration: Double
            switch splashStyle {
            case "video": duration = 3.0
            case "dance": duration = 14.0
            default: duration = 1.35
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                dismissSplash()
            }
        }
        .sheet(isPresented: $showIconPicker) {
            IconPickerView()
        }
        .onChange(of: scenePhase) { phase in
            // 從 Wi-Fi 設定回到 App 時自動重試連線，連上自動進入介面
            if phase == .active && isOffline {
                reloadToken += 1
            }
        }
    }

    /// 開啟 iOS Wi-Fi 設定頁；失敗時退回開啟本 App 的設定頁。
    private func openWiFiSettings() {
        if let url = URL(string: "App-prefs:root=WIFI") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success, let fallback = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(fallback)
                }
            }
        } else if let fallback = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(fallback)
        }
    }

    private func dismissSplash() {
        guard showSplash else { return }
        withAnimation(.easeOut(duration: 0.35)) {
            showSplash = false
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

            Text("請先連上 ESP32 熱點 RC SuperXX-7E57\n按下方按鈕前往 Wi-Fi 設定連接\n連好後回到 App 會自動重新連線。")
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)

            Button {
                openWiFiSettings()
            } label: {
                Text("前往 Wi-Fi 設定")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 14)
                    .background(Color(red: 1.0, green: 0.18, blue: 0.55))
                    .cornerRadius(14)
            }

            Button {
                isOffline = false
                reloadToken += 1
            } label: {
                Text("重新連線")
                    .font(.headline)
                    .foregroundColor(Color(red: 1.0, green: 0.18, blue: 0.55))
                    .padding(.horizontal, 36)
                    .padding(.vertical, 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color(red: 1.0, green: 0.18, blue: 0.55), lineWidth: 1.5))
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

/// 啟動動畫：黑底，RC SuperXX 標誌淡入縮放＋粉紅進度掃光，
/// 約 1.35 秒由 ContentView 淡出；WebView 同時在背景預載。
struct SplashView: View {
    @State private var appeared = false
    @State private var pulse = false

    private let pink = Color(red: 1.0, green: 0.18, blue: 0.55)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 粉紅光暈脈衝
            Circle()
                .fill(pink.opacity(0.22))
                .frame(width: 260, height: 260)
                .blur(radius: 60)
                .scaleEffect(pulse ? 1.25 : 0.85)
                .opacity(appeared ? 1 : 0)

            VStack(spacing: 22) {
                ZStack {
                    RoundedRectangle(cornerRadius: 26)
                        .fill(Color.black)
                        .frame(width: 112, height: 112)
                        .overlay(
                            RoundedRectangle(cornerRadius: 26)
                                .stroke(pink, lineWidth: 3))
                        .shadow(color: pink.opacity(0.65), radius: 22)
                    Text("RC")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .italic()
                        .foregroundColor(pink)
                }
                .scaleEffect(appeared ? 1 : 0.6)

                Text("RC SuperXX")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .italic()
                    .foregroundColor(.white)
                    .scaleEffect(appeared ? 1 : 0.85)

                Text("ESP32 調教系統")
                    .font(.subheadline.bold())
                    .foregroundColor(.gray)

                // 進度掃光條
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 190, height: 5)
                    Capsule()
                        .fill(pink)
                        .frame(width: appeared ? 190 : 0, height: 5)
                        .shadow(color: pink.opacity(0.8), radius: 6)
                }
                .padding(.top, 6)
            }
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

/// App 圖示切換：內建三張（我的照片＝主圖示、粉紅 RC、黑底 RC），
/// 用 iOS alternate app icons 切換；「復原預設」回到主圖示（照片）。
struct IconPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName
    @AppStorage("splashStyle") private var splashStyle = "video"
    @AppStorage("splashSound") private var splashSound = true  // 啟動動畫聲音，預設開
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

                Section(header: Text("啟動動畫")) {
                    splashRow(style: "video", title: "影片動畫",
                              systemImage: "play.rectangle.fill")
                    splashRow(style: "logo", title: "RC 標誌動畫",
                              systemImage: "sparkles")
                    splashRow(style: "dance", title: "跳舞影片動畫",
                              systemImage: "video.fill")
                }

                Section(header: Text("啟動動畫聲音")) {
                    Toggle(isOn: $splashSound) {
                        HStack(spacing: 14) {
                            Image(systemName: splashSound ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.system(size: 22))
                                .foregroundColor(pink)
                                .frame(width: 52, height: 52)
                            Text(splashSound ? "聲音：開" : "聲音：關")
                                .foregroundColor(.primary)
                        }
                    }
                    .tint(pink)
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

    @ViewBuilder
    private func splashRow(style: String, title: String, systemImage: String) -> some View {
        Button {
            splashStyle = style
        } label: {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.system(size: 22))
                    .foregroundColor(pink)
                    .frame(width: 52, height: 52)
                Text(title)
                    .foregroundColor(.primary)
                Spacer()
                if splashStyle == style {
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
    var onConnectionTimeout: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(isOffline: $isOffline, onConnectionTimeout: onConnectionTimeout)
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

        context.coordinator.startLoad(webView, url: url)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onConnectionTimeout = onConnectionTimeout
        if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            context.coordinator.startLoad(webView, url: url)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isOffline: Bool
        var onConnectionTimeout: () -> Void
        weak var webView: WKWebView?
        var lastReloadToken = 0

        // 連線逾時：每次開始載入啟動 10 秒計時，成功或失敗即取消；
        // generation 防止舊計時誤觸新載入
        private var timeoutWorkItem: DispatchWorkItem?
        private var loadGeneration = 0
        private let connectionTimeout: TimeInterval = 10

        init(isOffline: Binding<Bool>, onConnectionTimeout: @escaping () -> Void) {
            _isOffline = isOffline
            self.onConnectionTimeout = onConnectionTimeout
        }

        /// 開始載入並啟動 10 秒逾時計時（App 開啟、重新連線、回前景重試都走這裡）
        func startLoad(_ webView: WKWebView, url: URL) {
            startTimeoutTimer()
            webView.load(URLRequest(url: url))
        }

        private func startTimeoutTimer() {
            timeoutWorkItem?.cancel()
            loadGeneration += 1
            let generation = loadGeneration
            let workItem = DispatchWorkItem { [weak self] in
                guard let self = self, self.loadGeneration == generation else { return }
                // 10 秒未載入完成：顯示離線頁，並結束啟動動畫讓離線頁看得到
                self.isOffline = true
                self.onConnectionTimeout()
            }
            timeoutWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + connectionTimeout,
                                          execute: workItem)
        }

        private func cancelTimeoutTimer() {
            timeoutWorkItem?.cancel()
            timeoutWorkItem = nil
            loadGeneration += 1
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            startTimeoutTimer()
            webView?.reload()
            sender.endRefreshing()
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            cancelTimeoutTimer()
            isOffline = false
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            // 使用者取消載入不算離線
            if (error as NSError).code != NSURLErrorCancelled {
                cancelTimeoutTimer()
                isOffline = true
                onConnectionTimeout()
            }
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled {
                cancelTimeoutTimer()
                isOffline = true
                onConnectionTimeout()
            }
        }
    }
}

/// 影片啟動動畫：播放 bundle 內的 launch.mp4（聲音依開關、正方形置中、白底），
/// 播完或由 ContentView 約 3 秒後淡出；點一下可跳過。影片缺失時退回標誌動畫。
struct VideoSplashView: View {
    var onFinish: () -> Void

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            if let url = Bundle.main.url(forResource: "launch", withExtension: "mp4") {
                VideoPlayerView(url: url, onFinish: onFinish)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity)
            } else {
                SplashView()
            }
        }
    }
}

/// 跳舞影片啟動動畫：播放 bundle 內的 launch2.mp4（聲音依開關、直式全螢幕、
/// 黑底、完整顯示不裁切），整支播完淡出；點一下可跳過。影片缺失時退回標誌動畫。
struct DanceSplashView: View {
    var onFinish: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let url = Bundle.main.url(forResource: "launch2", withExtension: "mp4") {
                VideoPlayerView(url: url, onFinish: onFinish,
                                backgroundColor: .black)
                    .ignoresSafeArea()
            } else {
                SplashView()
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) {
                            onFinish()
                        }
                    }
            }
        }
    }
}

struct VideoPlayerView: UIViewRepresentable {
    let url: URL
    var onFinish: () -> Void
    var backgroundColor: UIColor = .white

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.backgroundColor = backgroundColor
        // 聲音開關（選單設定，預設開）：開＝播放原聲，靜音鍵開啟也出聲；
        // 關＝靜音播放
        let soundOn = UserDefaults.standard.object(forKey: "splashSound") as? Bool ?? true
        if soundOn {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = !soundOn
        player.volume = 1.0
        player.actionAtItemEnd = .pause
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        context.coordinator.player = player
        context.coordinator.observeEnd(item: item)
        player.play()
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {}

    static func dismantleUIView(_ uiView: PlayerUIView, coordinator: Coordinator) {
        // 點按跳過或淡出移除時停播並釋放音訊工作階段
        coordinator.player?.pause()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    final class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    final class Coordinator: NSObject {
        var player: AVPlayer?
        var onFinish: () -> Void
        private var observer: NSObjectProtocol?

        init(onFinish: @escaping () -> Void) {
            self.onFinish = onFinish
        }

        func observeEnd(item: AVPlayerItem) {
            observer = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item, queue: .main) { [weak self] _ in
                self?.onFinish()
            }
        }

        deinit {
            if let observer = observer {
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }
}
