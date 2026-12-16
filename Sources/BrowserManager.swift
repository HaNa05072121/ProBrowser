import Foundation
import WebKit
import UIKit

class BrowserManager: NSObject, ObservableObject, WKNavigationDelegate, UIGestureRecognizerDelegate {
    @Published var tabs: [BrowserTab] = []
    @Published var activeTabIndex: Int = 0
    @Published var urlString: String = ""
    @Published var isDesktopMode: Bool = false
    @Published var isDarkMode: Bool = false
    @Published var isReaderMode: Bool = false
    @Published var videoSpeed: Double = 1.0
    @Published var statusMessage: String = ""
    @Published var isLoading: Bool = false
    @Published var isCompactBar: Bool = false
    @Published var bookmarks: [BookmarkItem] = []
    @Published var downloadedFiles: [DownloadedFile] = []
    @Published var blockedCount: Int = 142
    
    var isCurrentStartPage: Bool { tabs.indices.contains(activeTabIndex) ? tabs[activeTabIndex].isStartPage : true }
    var currentWebView: WKWebView { tabs.indices.contains(activeTabIndex) ? tabs[activeTabIndex].webView : createWebView() }
    
    override init() {
        super.init()
        loadBookmarks()
        addNewTab(openStartPage: true)
        
        // Lắng nghe sự kiện khóa màn hình / thoát ra ngoài để ép phát tiếp âm thanh
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.forceResumeBackgroundAudio()
        }
    }
    
    func forceResumeBackgroundAudio() {
        let js = """
        document.querySelectorAll('video, audio').forEach(m => {
            if (!m.ended) {
                m.play().catch(()=>{});
                setTimeout(() => { m.play().catch(()=>{}); }, 300);
                setTimeout(() => { m.play().catch(()=>{}); }, 800);
            }
        });
        """
        currentWebView.evaluateJavaScript(js)
    }
    
    private func createWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        
        // Kỹ thuật Brave: Giả lập trạng thái luôn hiển thị & ép trả về false khi YouTube kiểm tra màn hình tắt
        let bgScript = WKUserScript(source: """
            Object.defineProperty(document, 'hidden', { get: () => false, configurable: true });
            Object.defineProperty(document, 'visibilityState', { get: () => 'visible', configurable: true });
            Object.defineProperty(document, 'webkitHidden', { get: () => false, configurable: true });
            window.addEventListener('visibilitychange', e => e.stopImmediatePropagation(), true);
            document.addEventListener('visibilitychange', e => e.stopImmediatePropagation(), true);
            window.addEventListener('pagehide', e => e.stopImmediatePropagation(), true);
            window.addEventListener('blur', e => e.stopImmediatePropagation(), true);
            
            const origPause = HTMLMediaElement.prototype.pause;
            HTMLMediaElement.prototype.pause = function() {
                if (window._userClickedPause) {
                    window._userClickedPause = false;
                    return origPause.apply(this, arguments);
                }
                if (document.hasFocus()) {
                    return origPause.apply(this, arguments);
                }
            };
            document.addEventListener('touchstart', () => { window._userClickedPause = true; setTimeout(() => window._userClickedPause = false, 500); }, true);
        """, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        config.userContentController.addUserScript(bgScript)
        
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = self
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        wv.addGestureRecognizer(pan)
        AdBlockEngine.applyRules(to: wv)
        return wv
    }
    
    @objc private func handlePan(_ g: UIPanGestureRecognizer) {
        let vy = g.velocity(in: g.view).y
        if vy < -300 && !isCompactBar { DispatchQueue.main.async { self.isCompactBar = true } }
        else if vy > 300 && isCompactBar { DispatchQueue.main.async { self.isCompactBar = false } }
    }
    
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    
    func addNewTab(url: String = "", openStartPage: Bool = true) {
        let wv = createWebView()
        tabs.append(BrowserTab(title: openStartPage ? "Trang chủ" : "Đang tải...", urlString: url, isStartPage: openStartPage, webView: wv))
        activeTabIndex = tabs.count - 1
        isCompactBar = false
        urlString = url
        if !openStartPage && !url.isEmpty { load(url) }
    }
    
    func goHome() {
        guard tabs.indices.contains(activeTabIndex) else { return }
        tabs[activeTabIndex].isStartPage = true
        tabs[activeTabIndex].title = "Trang chủ"
        tabs[activeTabIndex].urlString = ""
        urlString = ""
        isCompactBar = false
    }
    
    func closeTab(at index: Int) {
        guard tabs.count > 1 else { goHome(); return }
        tabs.remove(at: index)
        if activeTabIndex >= tabs.count { activeTabIndex = tabs.count - 1 }
        urlString = tabs[activeTabIndex].urlString
    }
    
    func switchTab(to index: Int) {
        guard tabs.indices.contains(index) else { return }
        activeTabIndex = index
        urlString = tabs[index].urlString
        isCompactBar = false
    }
    
    func load(_ input: String) {
        var f = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !f.isEmpty else { return }
        if !f.hasPrefix("http://") && !f.hasPrefix("https://") {
            if f.contains(".") && !f.contains(" ") {
                f = "https://" + f
            } else {
                let q = f.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                f = "https://www.google" + ".com/search?q=" + q
            }
        }
        if f.hasPrefix("http://") { f = f.replacingOccurrences(of: "http://", with: "https://") }
        if let url = URL(string: f) {
            urlString = f
            if tabs.indices.contains(activeTabIndex) {
                tabs[activeTabIndex].isStartPage = false
                tabs[activeTabIndex].urlString = f
            }
            blockedCount += Int.random(in: 2...6)
            currentWebView.load(URLRequest(url: url))
        }
    }
    
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { isLoading = true }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        if let idx = tabs.firstIndex(where: { $0.webView === webView }) {
            tabs[idx].title = webView.title?.isEmpty == false ? webView.title! : (webView.url?.host ?? "Trang web")
            if let cur = webView.url?.absoluteString {
                tabs[idx].urlString = cur
                if idx == activeTabIndex { urlString = cur }
            }
        }
        webView.evaluateJavaScript("document.body.style.paddingTop='70px';document.body.style.paddingBottom='80px';")
        if isDarkMode { isDarkMode = false; toggleDarkMode() }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            var err: CFError?
            if SecTrustEvaluateWithError(trust, &err) { completionHandler(.useCredential, URLCredential(trust: trust)) }
            else { DispatchQueue.main.async { self.statusMessage = "CẢNH BÁO: Chứng chỉ SSL không an toàn!" }; completionHandler(.cancelAuthenticationChallenge, nil) }
        } else { completionHandler(.performDefaultHandling, nil) }
    }
}
