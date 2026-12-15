import Foundation
import WebKit

extension BrowserManager {
    func translateCurrentPageToVietnamese() {
        guard !isCurrentStartPage, !urlString.isEmpty,
              let encoded = urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            statusMessage = "Hãy mở một trang web trước khi dịch!"
            return
        }
        statusMessage = "Đang dịch trang sang Tiếng Việt..."
        load("https://google.com")
    }
    
    func toggleReaderMode() {
        isReaderMode.toggle()
        if isReaderMode {
            let js = """
            (function() {
                var a = document.querySelector('article') || document.querySelector('main') || document.body;
                document.body.innerHTML = '<div style="max-width:680px;margin:95px auto 110px auto;padding:20px;font-family:-apple-system,sans-serif;font-size:19px;line-height:1.7;color:#1c1c1e;background:#f9f6f0;border-radius:16px;">' + a.innerHTML + '</div>';
                document.body.style.background = '#efeae1';
            })();
            """
            currentWebView.evaluateJavaScript(js)
            statusMessage = "Đã bật Chế độ Đọc Sách dịu mắt"
        } else { currentWebView.reload() }
    }
    
    func summarizeWithAI() {
        statusMessage = "Đang mở Trợ lý AI..."
        currentWebView.evaluateJavaScript("document.body.innerText") { res, _ in
            let raw = (res as? String ?? "").replacingOccurrences(of: "\n", with: " ")
            let trimmed = String(raw.prefix(1800))
            let prompt = trimmed.isEmpty ? "Xin chào AI" : "Tóm tắt ngắn gọn các ý chính bằng tiếng Việt từ nội dung sau: \(trimmed)"
            let enc = prompt.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            DispatchQueue.main.async {
                self.statusMessage = ""
                self.addNewTab(url: "https://perplexity.ai", openStartPage: false)
            }
        }
    }
    
    func toggleDesktopMode() {
        isDesktopMode.toggle()
        currentWebView.customUserAgent = isDesktopMode ? "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36" : nil
        currentWebView.reload()
    }
    
    func toggleDarkMode() {
        isDarkMode.toggle()
        if isDarkMode {
            let css = "html{filter:invert(90%) hue-rotate(180deg)!important;background:#111!important;}img,video{filter:invert(100%) hue-rotate(180deg)!important;}"
            currentWebView.evaluateJavaScript("var s=document.createElement('style');s.id='pro-dark';s.innerHTML='\(css)';document.head.appendChild(s);")
        } else { currentWebView.evaluateJavaScript("document.getElementById('pro-dark')?.remove();") }
    }
    
    func cycleVideoSpeed() {
        let speeds = [1.0, 1.5, 2.0, 3.0]
        videoSpeed = speeds[((speeds.firstIndex(of: videoSpeed) ?? 0) + 1) % speeds.count]
        currentWebView.evaluateJavaScript("document.querySelectorAll('video').forEach(v=>v.playbackRate=\(videoSpeed));")
        statusMessage = "Tốc độ video: \(videoSpeed)x"
    }
    
    func skipVideoAds() {
        currentWebView.evaluateJavaScript("document.querySelectorAll('video').forEach(v=>{if(v.duration)v.currentTime=v.duration-0.1;});document.querySelectorAll('.ytp-ad-skip-button,.ytp-skip-ad-button').forEach(b=>b.click());")
        statusMessage = "Đã tua nhanh quảng cáo!"
    }
    
    func savePageAsPDF() {
        statusMessage = "Đang xuất trang thành PDF..."
        currentWebView.createPDF(configuration: WKPDFConfiguration()) { res in
            DispatchQueue.main.async {
                if case .success(let data) = res {
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    try? data.write(to: docs.appendingPathComponent("WebPage_\(Int(Date().timeIntervalSince1970)).pdf"))
                    self.refreshDownloads()
                    self.statusMessage = "Đã lưu PDF vào mục Tệp tải!"
                }
            }
        }
    }
    
    func detectAndDownloadVideo() {
        let js = "(function(){var v=document.querySelectorAll('video');for(var i=0;i<v.length;i++){if(v[i].src&&v[i].src.startsWith('http'))return v[i].src;var s=v[i].querySelectorAll('source');for(var j=0;j<s.length;j++){if(s[j].src&&s[j].src.startsWith('http'))return s[j].src;}}return '';})();"
        currentWebView.evaluateJavaScript(js) { res, _ in
            if let str = res as? String, !str.isEmpty, let url = URL(string: str) {
                self.statusMessage = "Đang tải video..."
                URLSession.shared.downloadTask(with: url) { tmp, _, _ in
                    guard let tmp = tmp else { return }
                    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                    try? FileManager.default.moveItem(at: tmp, to: docs.appendingPathComponent("Video_\(Int(Date().timeIntervalSince1970)).mp4"))
                    DispatchQueue.main.async { self.refreshDownloads(); self.statusMessage = "Đã tải xong video vào mục Tệp tải!" }
                }.resume()
            } else { self.statusMessage = "Không tìm thấy video trực tiếp trên trang này." }
        }
    }
    
    func refreshDownloads() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if let files = try? FileManager.default.contentsOfDirectory(at: docs, includingPropertiesForKeys: [.fileSizeKey]) {
            downloadedFiles = files.map { u in
                let sz = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                return DownloadedFile(name: u.lastPathComponent, url: u, size: String(format: "%.1f MB", Double(sz) / 1_048_576.0))
            }
        }
    }
    
    func deleteDownload(at offsets: IndexSet) {
        offsets.forEach { try? FileManager.default.removeItem(at: downloadedFiles[$0].url) }
        refreshDownloads()
    }
    
    func addCurrentBookmark() {
        guard !isCurrentStartPage, !urlString.isEmpty else { return }
        let title = currentWebView.title?.isEmpty == false ? currentWebView.title! : urlString
        if !bookmarks.contains(where: { $0.urlString == urlString }) {
            bookmarks.insert(BookmarkItem(title: title, urlString: urlString), at: 0)
            saveBookmarks()
            statusMessage = "Đã lưu vào Dấu trang ★"
        }
    }
    
    func removeBookmark(at offsets: IndexSet) { bookmarks.remove(atOffsets: offsets); saveBookmarks() }
    func saveBookmarks() { if let d = try? JSONEncoder().encode(bookmarks) { UserDefaults.standard.set(d, forKey: "ProBrowserBookmarks") } }
    func loadBookmarks() {
        if let d = UserDefaults.standard.data(forKey: "ProBrowserBookmarks"), let dec = try? JSONDecoder().decode([BookmarkItem].self, from: d) { bookmarks = dec }
        else {
            bookmarks = [
                BookmarkItem(title: "YouTube", urlString: "https://youtube.com"),
                BookmarkItem(title: "Google", urlString: "https://google.com"),
                BookmarkItem(title: "Dịch Thuật", urlString: "https://google.com"),
                BookmarkItem(title: "Tin Tức NHK", urlString: "https://nhk.or.jp")
            ]
        }
    }
    
    func burnAllData() {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: Date(timeIntervalSince1970: 0)) {
            DispatchQueue.main.async { self.tabs.removeAll(); self.addNewTab(openStartPage: true); self.statusMessage = "Đã đốt sạch toàn bộ Tab, lịch sử & cookie!" }
        }
    }
}
