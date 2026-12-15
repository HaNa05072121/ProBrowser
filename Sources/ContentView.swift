import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var manager = BrowserManager()
    @State private var showTools = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Thanh địa chỉ
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.green)
                    .font(.subheadline)
                
                TextField("Tìm kiếm hoặc nhập web...", text: $manager.urlString, onCommit: {
                    manager.load(manager.urlString)
                })
                .textFieldStyle(PlainTextFieldStyle())
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                
                if !manager.urlString.isEmpty {
                    Button(action: { manager.urlString = "" }) {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
                    }
                }
                
                Button(action: { manager.webView.reload() }) {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .padding(10)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            
            // Thanh thông báo trạng thái & cảnh báo bảo mật
            if !manager.statusMessage.isEmpty {
                HStack {
                    Text(manager.statusMessage)
                        .font(.caption)
                        .bold()
                        .foregroundColor(.white)
                    Spacer()
                    Button("Đóng") { manager.statusMessage = "" }
                        .font(.caption)
                        .foregroundColor(.yellow)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(manager.statusMessage.contains("CẢNH BÁO") ? Color.red : Color.blue)
            }
            
            // Khung hiển thị Web
            WebViewContainer(webView: manager.webView)
            
            // Thanh công cụ dưới cùng
            HStack {
                Button(action: { manager.webView.goBack() }) {
                    Image(systemName: "chevron.left").frame(maxWidth: .infinity)
                }
                Button(action: { manager.webView.goForward() }) {
                    Image(systemName: "chevron.right").frame(maxWidth: .infinity)
                }
                Button(action: { showTools.toggle() }) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity)
                }
                Button(action: { manager.detectAndDownloadVideo() }) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity)
                }
                Button(action: { manager.burnAllData() }) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                }
            }
            .font(.title3)
            .padding(.vertical, 12)
            .background(Color(.systemGray6))
        }
        .sheet(isPresented: $showTools) {
            VStack(spacing: 16) {
                Text("Bảng Điều Khiển ProBrowser Ultra")
                    .font(.headline)
                    .padding(.top)
                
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
                
                Button(action: {
                    showTools = false
                    manager.savePageAsPDF()
                }) {
                    Label("Lưu trang web thành file PDF (Đọc Offline)", systemImage: "doc.text.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                
                HStack {
                    Text("Giáp chống theo dõi & Chặn QC")
                    Spacer()
                    Text("Đang bật").foregroundColor(.green).bold()
                }
                .font(.footnote)
                
                Spacer()
            }
            .padding()
            .presentationDetents([.height(340)])
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
