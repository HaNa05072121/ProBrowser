import SwiftUI
import WebKit

struct StartPageView: View {
    @ObservedObject var manager: BrowserManager
    let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.08, blue: 0.16), Color(red: 0.11, green: 0.17, blue: 0.30), Color(red: 0.04, green: 0.06, blue: 0.12)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 115)
                    VStack(spacing: 8) {
                        Image(systemName: "globe.americas.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .cyan.opacity(0.5), radius: 14)
                        Text("ProBrowser Ultra").font(.title2).bold().foregroundColor(.white)
                    }
                    HStack(spacing: 20) {
                        VStack {
                            Text("\(manager.blockedCount)").font(.title3).bold().foregroundColor(.cyan)
                            Text("QC & Theo dõi đã chặn").font(.caption2).foregroundColor(.white.opacity(0.75))
                        }
                        Divider().background(Color.white.opacity(0.3)).frame(height: 30)
                        VStack {
                            Text("HTTPS").font(.title3).bold().foregroundColor(.green)
                            Text("Mã hóa bắt buộc").font(.caption2).foregroundColor(.white.opacity(0.75))
                        }
                    }
                    .padding(.horizontal, 24).padding(.vertical, 14)
                    .background(.ultraThinMaterial).cornerRadius(18)
                    
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Truy cập nhanh").font(.subheadline).bold().foregroundColor(.white.opacity(0.85)).padding(.horizontal, 4)
                        LazyVGrid(columns: columns, spacing: 18) {
                            ForEach(manager.bookmarks) { item in
                                Button(action: { manager.load(item.urlString) }) {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).frame(width: 56, height: 56)
                                            Text(String(item.title.prefix(1)).uppercased()).font(.title2).bold().foregroundColor(.white)
                                        }
                                        Text(item.title).font(.caption2).foregroundColor(.white.opacity(0.9)).lineLimit(1)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    Spacer().frame(height: 100)
                }
            }
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
