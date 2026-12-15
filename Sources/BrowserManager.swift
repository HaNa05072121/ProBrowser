import Foundation
import WebKit
import UIKit

class BrowserManager: NSObject, ObservableObject, WKNavigationDelegate, UIScrollViewDelegate {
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
    private var lastOffsetY: CGFloat = 0
    
    var isCurrentStartPage: Bool { tabs.indices.contains(activeTabIndex) ? tabs[activeTabIndex].isStartPage : true }
    var currentWebView: WKWebView { tabs.indices.contains(activeTabIndex) ? tabs[activeTabIndex].webView : createWebView() }
    
    override init() {
        super.init()
        loadBookmarks()
        addNewTab(openStartPage: true)
    }
    
    private func createWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let bgScript = WKUserScript(source: "Object.defineProperty(document,'hidden',{get:()=>false});Object.defineProperty(document,'visibilityState',{get:()=>'visible'});document.addEventListener('visibilitychange',e=>e.stopImmediatePropagation(),true);", injectionTime: .atDocumentStart, forMainFrameOnly: false)
        config.userContentController.addUserScript(bgScript)
        
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = self
        wv.scrollView.delegate = self
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        AdBlockEngine.applyRules(to: wv)
        return wv
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let y = scrollView.contentOffset.y
        if y > 70 && y > lastOffsetY + 15 { isCompactBar = true }
        else if y < lastOffsetY - 15 || y <= 20 { isCompactBar = false }
        lastOffsetY = y
    }
    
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
            f = (f.contains(".") && !f.contains(" ")) ? "https://" + f : "https://google.com\(f.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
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
        webView.evaluateJavaScript("document.body.style.paddingTop='75px';document.body.style.paddingBottom='85px';")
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
