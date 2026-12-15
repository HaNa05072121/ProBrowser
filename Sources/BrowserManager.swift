import Foundation
import WebKit
import UIKit

struct BrowserTab: Identifiable {
    let id = UUID()
    var title: String = "Trang mới"
    var urlString: String = "https://google.com"
    let webView: WKWebView
}

class BrowserManager: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var tabs: [BrowserTab] = []
    @Published var activeTabIndex: Int = 0
    @Published var urlString: String = "https://google.com"
    @Published var isDesktopMode: Bool = false
    @Published var isDarkMode: Bool = false
    @Published var videoSpeed: Double = 1.0
    @Published var statusMessage: String = ""
    @Published var isLoading: Bool = false
    
    var currentWebView: WKWebView {
        if tabs.indices.contains(activeTabIndex) {
            return tabs[activeTabIndex].webView
        }
        return createWebView()
    }
    
    override init() {
        super.init()
        addNewTab(url: "https://google.com")
    }
    
    private func createWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        
        let bgScript = WKUserScript(source: """
            Object.defineProperty(document, 'hidden', { get: () => false });
            Object.defineProperty(document, 'visibilityState', { get: () => 'visible' });
            document.addEventListener('visibilitychange', e => e.stopImmediatePropagation(), true);
        """, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        config.userContentController.addUserScript(bgScript)
        
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = self
        AdBlockEngine.applyRules(to: wv)
        return wv
    }
    
    func addNewTab(url: String = "https://google.com") {
        let wv = createWebView()
        let newTab = BrowserTab(urlString: url, webView: wv)
        tabs.append(newTab)
        activeTabIndex = tabs.count - 1
        load(url)
    }
    
    func closeTab(at index: Int) {
        guard tabs.count > 1 else {
            load("https://google.com")
            return
        }
        tabs.remove(at: index)
        if activeTabIndex >= tabs.count {
            activeTabIndex = tabs.count - 1
        }
        urlString = tabs[activeTabIndex].urlString
    }
    
    func switchTab(to index: Int) {
        guard tabs.indices.contains(index) else { return }
        activeTabIndex = index
        urlString = tabs[index].urlString
    }
    
    func load(_ input: String) {
        var formatted = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if !formatted.hasPrefix("http://") && !formatted.hasPrefix("https://") {
            if formatted.contains(".") && !formatted.contains(" ") {
                formatted = "https://" + formatted
            } else {
                let query = formatted.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                formatted = "https://google.com"
            }
        }
        if formatted.hasPrefix("http://") {
            formatted = formatted.replacingOccurrences(of: "http://", with: "https://")
        }
        if let url = URL(string: formatted) {
            urlString = formatted
            if tabs.indices.contains(activeTabIndex) {
                tabs[activeTabIndex].urlString = formatted
            }
            currentWebView.load(URLRequest(url: url))
        }
    }
    
    func summarizeWithAI() {
        statusMessage = "Đang mở trợ lý AI..."
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.statusMessage = ""
            self.addNewTab(url: "https://perplexity.ai")
        }
    }
    
    func toggleDesktopMode() {
        isDesktopMode.toggle()
        currentWebView.customUserAgent = isDesktopMode ?
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36" : nil
        currentWebView.reload()
    }
    
    func toggleDarkMode() {
        isDarkMode.toggle()
        if isDarkMode {
            let css = "html { filter: invert(90%) hue-rotate(180deg) !important; background: #111 !important; } img, video { filter: invert(100%) hue-rotate(180deg) !important; }"
            let js = "var style = document.createElement('style'); style.id = 'pro-dark'; style.innerHTML = '\(css)'; document.head.appendChild(style);"
            currentWebView.evaluateJavaScript(js)
        } else {
            currentWebView.evaluateJavaScript("document.getElementById('pro-dark')?.remove();")
        }
    }
    
    func cycleVideoSpeed() {
        let speeds = [1.0, 1.5, 2.0, 3.0]
        if let idx = speeds.firstIndex(of: videoSpeed) {
            videoSpeed = speeds[(idx + 1) % speeds.count]
        } else {
            videoSpeed = 1.0
        }
        currentWebView.evaluateJavaScript("document.querySelectorAll('video').forEach(v => v.playbackRate = \(videoSpeed));")
        statusMessage = "Tốc độ video: \(videoSpeed)x"
    }
    
    func skipVideoAds() {
        let js = """
        document.querySelectorAll('video').forEach(v => { if(v.duration) v.currentTime = v.duration - 0.1; });
        document.querySelectorAll('.ytp-ad-skip-button, .ytp-skip-ad-button').forEach(b => b.click());
        """
        currentWebView.evaluateJavaScript(js)
        statusMessage = "Đã tua nhanh quảng cáo!"
    }
    
    func savePageAsPDF() {
        statusMessage = "Đang lưu trang thành PDF..."
        currentWebView.createPDF(configuration: WKPDFConfiguration()) { result in
            DispatchQueue.main.async {
                if case .success(let data) = result {
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    let dest = docs.appendingPathComponent("WebPage_\(Int(Date().timeIntervalSince1970)).pdf")
                    try? data.write(to: dest)
                    self.statusMessage = "Đã lưu PDF vào Tệp (On My iPhone -> ProBrowser)!"
                }
            }
        }
    }
    
    func detectAndDownloadVideo() {
        let js = """
        (function() {
            var videos = document.querySelectorAll('video');
            for (var i = 0; i < videos.length; i++) {
                if (videos[i].src && videos[i].src.startsWith('http')) return videos[i].src;
                var sources = videos[i].querySelectorAll('source');
                for (var j = 0; j < sources.length; j++) {
                    if (sources[j].src && sources[j].src.startsWith('http')) return sources[j].src;
                }
            }
            return '';
        })();
        """
        currentWebView.evaluateJavaScript(js) { result, _ in
            if let videoUrlString = result as? String, !videoUrlString.isEmpty, let url = URL(string: videoUrlString) {
                self.statusMessage = "Đang tải video..."
                URLSession.shared.downloadTask(with: url) { tempURL, _, _ in
                    guard let tempURL = tempURL else { return }
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    let dest = docs.appendingPathComponent("Video_\(Int(Date().timeIntervalSince1970)).mp4")
                    try? FileManager.default.moveItem(at: tempURL, to: dest)
                    DispatchQueue.main.async {
                        self.statusMessage = "Đã tải xong video vào ứng dụng Tệp!"
                    }
                }.resume()
            } else {
                self.statusMessage = "Không tìm thấy video trực tiếp trên trang này."
            }
        }
    }
    
    func burnAllData() {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: Date(timeIntervalSince1970: 0)) {
            DispatchQueue.main.async {
                self.tabs.removeAll()
                self.addNewTab(url: "https://google.com")
                self.statusMessage = "Đã đốt sạch toàn bộ Tab, lịch sử & cookie!"
            }
        }
    }
    
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        if let index = tabs.firstIndex(where: { $0.webView === webView }) {
            tabs[index].title = webView.title?.isEmpty == false ? webView.title! : (webView.url?.host ?? "Trang web")
            if let current = webView.url?.absoluteString {
                tabs[index].urlString = current
                if index == activeTabIndex { urlString = current }
            }
        }
        if isDarkMode {
            isDarkMode = false
            toggleDarkMode()
        }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let serverTrust = challenge.protectionSpace.serverTrust {
            var error: CFError?
            if SecTrustEvaluateWithError(serverTrust, &error) {
                completionHandler(.useCredential, URLCredential(trust: serverTrust))
            } else {
                DispatchQueue.main.async {
                    self.statusMessage = "CẢNH BÁO: Chứng chỉ SSL trang này không an toàn!"
                }
                completionHandler(.cancelAuthenticationChallenge, nil)
            }
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
