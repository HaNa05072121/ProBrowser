import SwiftUI
import QuickLook

struct ToolsSheetView: View {
    @ObservedObject var manager: BrowserManager
    @Binding var showTools: Bool
    @Binding var showBookmarks: Bool
    @Binding var showDownloads: Bool
    @Binding var showHistory: Bool
    
    var body: some View {
        VStack(spacing: 14) {
            Text("Bảng Điều Khiển ProBrowser V6.0").font(.headline).padding(.top)
            Toggle("Giả lập Trình duyệt PC (Windows)", isOn: Binding(get: { manager.isDesktopMode }, set: { _ in manager.toggleDesktopMode() }))
            Toggle("Chế độ Ban Đêm (Force Dark Mode)", isOn: Binding(get: { manager.isDarkMode }, set: { _ in manager.toggleDarkMode() }))
            Toggle("Chế độ Đọc Sách (Reader Mode)", isOn: Binding(get: { manager.isReaderMode }, set: { _ in manager.toggleReaderMode() }))
            Divider()
            HStack(spacing: 8) {
                Button(action: { manager.cycleVideoSpeed() }) { Label("\(String(format: "%.1f", manager.videoSpeed))x", systemImage: "gauge.with.dots.needle.67percent").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                Button(action: { manager.skipVideoAds() }) { Label("Tua QC", systemImage: "forward.end.fill").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                Button(action: { showTools = false; showBookmarks = true }) { Label("Dấu trang", systemImage: "star.fill").frame(maxWidth: .infinity) }.buttonStyle(.bordered).tint(.orange)
                Button(action: { showTools = false; showHistory = true }) { Label("Lịch sử", systemImage: "clock.fill").frame(maxWidth: .infinity) }.buttonStyle(.bordered).tint(.purple)
            }
            HStack(spacing: 8) {
                Button(action: { showTools = false; manager.detectAndDownloadVideo() }) { Label("Tải Video", systemImage: "arrow.down.circle.fill").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).tint(.green)
                Button(action: { showTools = false; manager.savePageAsPDF() }) { Label("Lưu PDF", systemImage: "doc.text.fill").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)
                Button(action: { showTools = false; manager.refreshDownloads(); showDownloads = true }) { Label("Tệp tải", systemImage: "folder.fill").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).tint(.indigo)
                if let url = URL(string: manager.urlString), !manager.isCurrentStartPage {
                    ShareLink(item: url) { Label("Chia sẻ", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).tint(.cyan)
                }
            }
            Spacer()
        }
        .padding()
        .presentationDetents([.height(350)])
    }
}

struct HistorySheetView: View {
    @ObservedObject var manager: BrowserManager
    @Binding var showHistory: Bool
    var body: some View {
        NavigationView {
            List {
                if manager.historyItems.isEmpty {
                    Text("Chưa có lịch sử duyệt web nào.").foregroundColor(.secondary)
                } else {
                    ForEach(manager.historyItems) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).font(.headline).lineLimit(1)
                            Text(item.urlString).font(.caption).foregroundColor(.secondary).lineLimit(1)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { manager.load(item.urlString); showHistory = false }
                    }
                }
            }
            .navigationTitle("Lịch Sử Duyệt Web").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Đóng") { showHistory = false } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xóa hết") { manager.historyItems.removeAll(); UserDefaults.standard.removeObject(forKey: "ProBrowserHistory") }.foregroundColor(.red)
                }
            }
        }
    }
}

struct BookmarksSheetView: View {
    @ObservedObject var manager: BrowserManager
    @Binding var showBookmarks: Bool
    var body: some View {
        NavigationView {
            List {
                ForEach(manager.bookmarks) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).font(.headline).lineLimit(1)
                        Text(item.urlString).font(.caption).foregroundColor(.secondary).lineLimit(1)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { manager.load(item.urlString); showBookmarks = false }
                }
                .onDelete(perform: manager.removeBookmark)
            }
            .navigationTitle("Dấu Trang Đã Lưu").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Đóng") { showBookmarks = false } }
                ToolbarItem(placement: .navigationBarTrailing) { Button(action: { manager.addCurrentBookmark() }) { Label("Lưu", systemImage: "plus") } }
            }
        }
    }
}

struct DownloadsSheetView: View {
    @ObservedObject var manager: BrowserManager
    @Binding var showDownloads: Bool
    @State private var previewURL: URL?
    var body: some View {
        NavigationView {
            List {
                if manager.downloadedFiles.isEmpty {
                    Text("Chưa có video hoặc file PDF nào được tải về.").foregroundColor(.secondary)
                } else {
                    ForEach(manager.downloadedFiles) { file in
                        HStack {
                            Image(systemName: file.name.hasSuffix(".mp4") ? "film.fill" : "doc.richtext.fill").foregroundColor(file.name.hasSuffix(".mp4") ? .green : .blue)
                            VStack(alignment: .leading) {
                                Text(file.name).font(.subheadline).bold().lineLimit(1)
                                Text(file.size).font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "eye.fill").foregroundColor(.blue)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { previewURL = file.url }
                    }
                    .onDelete(perform: manager.deleteDownload)
                }
            }
            .navigationTitle("Tệp Đã Tải (\(manager.downloadedFiles.count))").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarLeading) { Button("Đóng") { showDownloads = false } } }
            .quickLookPreview($previewURL)
        }
    }
}

struct TabsSheetView: View {
    @ObservedObject var manager: BrowserManager
    @Binding var showTabs: Bool
    var body: some View {
        NavigationView {
            List {
                ForEach(Array(manager.tabs.enumerated()), id: \.element.id) { index, tab in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tab.title).font(.headline).lineLimit(1)
                            Text(tab.isStartPage ? "Màn hình chính" : tab.urlString).font(.caption).foregroundColor(.secondary).lineLimit(1)
                        }
                        Spacer()
                        if index == manager.activeTabIndex { Image(systemName: "checkmark.circle.fill").foregroundColor(.blue) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { manager.switchTab(to: index); showTabs = false }
                }
                .onDelete { $0.forEach { manager.closeTab(at: $0) } }
            }
            .navigationTitle("Các Tab (\(manager.tabs.count))").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Đóng") { showTabs = false } }
                ToolbarItem(placement: .navigationBarTrailing) { Button(action: { manager.addNewTab(); showTabs = false }) { Image(systemName: "plus") } }
            }
        }
    }
}
