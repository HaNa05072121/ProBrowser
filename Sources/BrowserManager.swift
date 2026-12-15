import Foundation
import WebKit
import UIKit

class BrowserManager: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var urlString: String = "https://google.com"
    @Published var isDesktopMode: Bool = false
    @Published var isDarkMode: Bool = false
    @Published var videoSpeed: Double = 1.0
    @Published var statusMessage: String = ""
    
    let webView: WKWebView
    
    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        
        // Ép phát video chạy nền không dừng khi thoát app hoặc tắt màn hình
        let bgScript = WKUserScript(source: """
            Object.defineProperty(document, 'hidden', { get: () => false });
            Object.defineProperty(document, 'visibilityState', { get: () => 'visible' });
            document.addEventListener('visibilitychange', e => e.stopImmediatePropagation(), true);
        """, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        config.userContentController.addUserScript(bgScript)
        
        self.webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        self.webView.navigationDelegate = self
        AdBlockEngine.applyRules(to: self.webView)
        load(urlString)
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
        // Ép nâng cấp lên HTTPS an toàn
        if formatted.hasPrefix("http://") {
            formatted = formatted.replacingOccurrences(of: "http://", with: "https://")
        }
        if let url = URL(string: formatted) {
            urlString = formatted
            webView.load(URLRequest(url: url))
        }
    }
    
    func toggleDesktopMode() {
        isDesktopMode.toggle()
        webView.customUserAgent = isDesktopMode ?
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36" : nil
        webView.reload()
    }
    
    func toggleDarkMode() {
        isDarkMode.toggle()
        if isDarkMode {
            let css = "html { filter: invert(90%) hue-rotate(180deg) !important; background: #111 !important; } img, video { filter: invert(100%) hue-rotate(180deg) !important; }"
            let js = "var style = document.createElement('style'); style.id = 'pro-dark'; style.innerHTML = '\(css)'; document.head.appendChild(style);"
            webView.evaluateJavaScript(js)
        } else {
            webView.evaluateJavaScript("document.getElementById('pro-dark')?.remove();")
        }
    }
    
    func cycleVideoSpeed() {
        let speeds = [1.0, 1.5, 2.0, 3.0]
        if let idx = speeds.firstIndex(of: videoSpeed) {
            videoSpeed = speeds[(idx + 1) % speeds.count]
        } else {
            videoSpeed = 1.0
        }
        let js = "document.querySelectorAll('video').forEach(v => v.playbackRate = \(videoSpeed));"
        webView.evaluateJavaScript(js)
        statusMessage = "Tốc độ phát video: \(videoSpeed)x"
    }
    
    func skipVideoAds() {
        let js = """
        document.querySelectorAll('video').forEach(v => { if(v.duration) v.currentTime = v.duration - 0.1; });
        document.querySelectorAll('.ytp-ad-skip-button, .ytp-skip-ad-button').forEach(b => b.click());
        """
        webView.evaluateJavaScript(js)
        statusMessage = "Đã tua nhanh qua đoạn video/quảng cáo!"
    }
    
    func savePageAsPDF() {
        statusMessage = "Đang xuất trang web thành PDF..."
        let config = WKPDFConfiguration()
        webView.createPDF(configuration: config) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    let dest = docs.appendingPathComponent("WebPage_\(Int(Date().timeIntervalSince1970)).pdf")
                    try? data.write(to: dest)
                    self.statusMessage = "Đã lưu PDF vào Tệp (On My iPhone -> ProBrowser)!"
                case .failure:
                    self.statusMessage = "Lỗi khi xuất PDF trang này."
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
        webView.evaluateJavaScript(js) { result, _ in
            if let videoUrlString = result as? String, !videoUrlString.isEmpty, let url = URL(string: videoUrlString) {
                self.statusMessage = "Đang tải video về Tệp..."
                URLSession.shared.downloadTask(with: url) { tempURL, _, _ in
                    guard let tempURL = tempURL else { return }
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    let dest = docs.appendingPathComponent("Video_\(Int(Date().timeIntervalSince1970)).mp4")
                    try? FileManager.default.moveItem(at: tempURL, to: dest)
                    DispatchQueue.main.async {
                        self.statusMessage = "Đã lưu video vào Tệp (On My iPhone -> ProBrowser)!"
                    }
                }.resume()
            } else {
                self.statusMessage = "Không tìm thấy link video trực tiếp trên trang này."
            }
        }
    }
    
    func burnAllData() {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: Date(timeIntervalSince1970: 0)) {
            DispatchQueue.main.async {
                self.statusMessage = "Đã đốt sạch lịch sử, cookie & cache!"
                self.load("https://google.com")
            }
        }
    }
    
    // Kiểm tra chứng chỉ SSL chuẩn của Apple: Chỉ chặn nếu chứng chỉ thực sự giả mạo/lỗi
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let serverTrust = challenge.protectionSpace.serverTrust {
            var error: CFError?
            if SecTrustEvaluateWithError(serverTrust, &error) {
                completionHandler(.useCredential, URLCredential(trust: serverTrust))
            } else {
                DispatchQueue.main.async {
                    self.statusMessage = "CẢNH BÁO BẢO MẬT: Chứng chỉ SSL trang này giả mạo hoặc hết hạn!"
                }
                completionHandler(.cancelAuthenticationChallenge, nil)
            }
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url?.absoluteString {
            urlString = current
        }
        if isDarkMode {
            isDarkMode = false
            toggleDarkMode()
        }
    }
}
