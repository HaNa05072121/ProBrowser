import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var manager = BrowserManager()
    @State private var showTools = false
    @State private var showTabs = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Thanh địa chỉ bo tròn hiện đại
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.green)
                    .font(.caption)
                
                TextField("Tìm kiếm hoặc nhập web...", text: $manager.urlString, onCommit: {
                    manager.load(manager.urlString)
                })
                .font(.subheadline)
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                
                if !manager.urlString.isEmpty {
                    Button(action: { manager.urlString = "" }) {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.secondary).font(.caption)
                    }
                }
                
                Button(action: { manager.currentWebView.reload() }) {
                    Image(systemName: manager.isLoading ? "xmark" : "arrow.clockwise")
                        .font(.subheadline)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(14)
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 8)
            
            // Thanh tiến trình tải trang mỏng mượt
            if manager.isLoading {
                ProgressView()
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                    .frame(height: 2)
            }
            
            // Thông báo trạng thái
            if !manager.statusMessage.isEmpty {
                HStack {
                    Text(manager.statusMessage).font(.caption).bold().foregroundColor(.white)
                    Spacer()
                    Button("Đóng") { manager.statusMessage = "" }.font(.caption).foregroundColor(.yellow)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(manager.statusMessage.contains("CẢNH BÁO") ? Color.red : Color.blue)
            }
            
            // Khung hiển thị Web hiện tại
            WebViewContainer(webView: manager.currentWebView)
                .id(manager.activeTabIndex)
            
            // Thanh công cụ 6 nút chuẩn Safari Pro
            HStack {
                Button(action: { manager.currentWebView.goBack() }) {
                    Image(systemName: "chevron.left").frame(maxWidth: .infinity)
                }
                Button(action: { manager.currentWebView.goForward() }) {
                    Image(systemName: "chevron.right").frame(maxWidth: .infinity)
                }
                Button(action: { manager.summarizeWithAI() }) {
                    Image(systemName: "sparkles")
                        .foregroundColor(.purple)
                        .frame(maxWidth: .infinity)
                }
                Button(action: { showTools.toggle() }) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity)
                }
                Button(action: { showTabs.toggle() }) {
                    ZStack {
                        Image(systemName: "square")
                        Text("\(manager.tabs.count)").font(.system(size: 10, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                }
                Button(action: { manager.burnAllData() }) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                }
            }
            .font(.system(size: 18))
            .padding(.top, 10)
            .padding(.bottom, 4)
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        // Bảng quản lý Đa Tab
        .sheet(isPresented: $showTabs) {
            NavigationView {
                List {
                    ForEach(Array(manager.tabs.enumerated()), id: \.element.id) { index, tab in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tab.title).font(.headline).lineLimit(1)
                                Text(tab.urlString).font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }
                            Spacer()
                            if index == manager.activeTabIndex {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            manager.switchTab(to: index)
                            showTabs = false
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.forEach { manager.closeTab(at: $0) }
                    }
                }
                .navigationTitle("Các Tab Đang Mở (\(manager.tabs.count))")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Đóng") { showTabs = false }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: {
                            manager.addNewTab()
                            showTabs = false
                        }) {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
        }
        // Bảng công cụ Pro
        .sheet(isPresented: $showTools) {
            VStack(spacing: 16) {
                Text("ProBrowser Ultra V3.0").font(.headline).padding(.top)
                
                Toggle("Giả lập Trình duyệt PC (Windows)", isOn: Binding(
                    get: { manager.isDesktopMode },
                    set: { _ in manager.toggleDesktopMode() }
                ))
                
                Toggle("Chế độ Ban Đêm (Force Dark Mode)", isOn: Binding(
                    get: { manager.isDarkMode },
                    set: { _ in manager.toggleDarkMode() }
                ))
                
                Divider()
                
                HStack(spacing: 12) {
                    Button(action: { manager.cycleVideoSpeed() }) {
                        Label("Tốc độ: \(String(format: "%.1f", manager.videoSpeed))x", systemImage: "gauge.with.dots.needle.67percent")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    
                    Button(action: { manager.skipVideoAds() }) {
                        Label("Tua QC", systemImage: "forward.end.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                
                HStack(spacing: 12) {
                    Button(action: {
                        showTools = false
                        manager.detectAndDownloadVideo()
                    }) {
                        Label("Tải Video", systemImage: "arrow.down.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    
                    Button(action: {
                        showTools = false
                        manager.savePageAsPDF()
                    }) {
                        Label("Lưu PDF", systemImage: "doc.text.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                Spacer()
            }
            .padding()
            .presentationDetents([.height(320)])
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
