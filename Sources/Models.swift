import Foundation
import WebKit

struct BrowserTab: Identifiable {
    let id = UUID()
    var title: String = "Trang chủ"
    var urlString: String = ""
    var isStartPage: Bool = true
    let webView: WKWebView
}

struct BookmarkItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var urlString: String
}

struct DownloadedFile: Identifiable {
    let id = UUID()
    let name: String
    let url: URL
    let size: String
}
