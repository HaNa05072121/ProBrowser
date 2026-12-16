import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var manager = BrowserManager()
    @StateObject private var voice = VoiceSearchManager()
    @State private var showTools = false
    @State private var showTabs = false
    @State private var showBookmarks = false
    @State private var showDownloads = false
    @State private var showHistory = false
    
    var body: some View {
        ZStack {
            if manager.isCurrentStartPage {
                StartPageView(manager: manager).ignoresSafeArea()
            } else {
                WebViewContainer(webView: manager.currentWebView)
                    .id(manager.activeTabIndex)
                    .ignoresSafeArea()
            }
            
            VStack(spacing: 0) {
                if !manager.isCompactBar {
                    HStack(spacing: 8) {
                        Button(action: { manager.goHome() }) { Image(systemName: "house.fill").foregroundColor(.blue).font(.subheadline) }
                        Image(systemName: "lock.shield.fill").foregroundColor(.green).font(.caption)
                        
                        TextField(voice.isRecording ? "Đang nghe tiếng Việt..." : "Tìm kiếm hoặc nhập web...", text: $manager.urlString, onCommit: {
                            voice.stopRecording()
                            manager.load(manager.urlString)
                        })
                        .font(.subheadline)
                        .keyboardType(.webSearch)
                        .submitLabel(.go)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .onChange(of: manager.urlString) { newVal in
                            manager.fetchSuggestions(for: newVal)
                        }
                        
                        if !manager.urlString.isEmpty {
                            Button(action: { manager.urlString = ""; manager.searchSuggestions = [] }) { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary).font(.caption) }
                        }
                        
                        Button(action: {
                            voice.toggleRecording { text, isFinal in
                                manager.urlString = text
                                if isFinal { manager.load(text) }
                            }
                        }) {
                            Image(systemName: voice.isRecording ? "waveform.circle.fill" : "mic.fill")
                                .foregroundColor(voice.isRecording ? .red : .blue)
                                .font(.subheadline)
                        }
                        
                        if !manager.isCurrentStartPage {
                            Button(action: { manager.currentWebView.reload() }) { Image(systemName: manager.isLoading ? "xmark" : "arrow.clockwise").font(.subheadline) }
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(voice.isRecording ? Color.red : Color.white.opacity(0.35), lineWidth: 1))
                    .cornerRadius(18)
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
                    .padding(.horizontal, 12).padding(.top, 4)
                    
                    // Danh sách Gợi ý tìm kiếm Google xổ xuống ngay khi gõ
                    if !manager.searchSuggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(manager.searchSuggestions, id: \.self) { sug in
                                Button(action: { manager.load(sug) }) {
                                    HStack {
                                        Image(systemName: "magnifyingglass").font(.caption).foregroundColor(.secondary)
                                        Text(sug).font(.subheadline).foregroundColor(.primary)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 10)
                                }
                                Divider()
                            }
                        }
                        .background(.ultraThinMaterial)
                        .cornerRadius(14)
                        .padding(.horizontal, 14).padding(.top, 4)
                    }
                } else {
                    Button(action: { withAnimation { manager.isCompactBar = false } }) {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill").font(.caption2).foregroundColor(.green)
                            Text(manager.currentWebView.url?.host ?? "ProBrowser").font(.caption).bold()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 6)
                        .background(.ultraThinMaterial)
                        .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 0.8))
                        .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
                
                if manager.isLoading {
                    ProgressView().progressViewStyle(LinearProgressViewStyle(tint: .blue)).frame(height: 2).padding(.horizontal, 20).padding(.top, 4)
                }
                
                if !manager.statusMessage.isEmpty {
                    HStack {
                        Text(manager.statusMessage).font(.caption).bold().foregroundColor(.white)
                        Spacer()
                        Button("Đóng") { manager.statusMessage = "" }.font(.caption).foregroundColor(.yellow)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(manager.statusMessage.contains("CẢNH BÁO") ? Color.red.opacity(0.9) : Color.blue.opacity(0.9))
                    .cornerRadius(12).padding(.horizontal, 12).padding(.top, 6)
                }
                
                Spacer()
                
                if !manager.isCompactBar {
                    HStack {
                        Button(action: { manager.currentWebView.goBack() }) { Image(systemName: "chevron.left").frame(maxWidth: .infinity) }
                        Button(action: { manager.currentWebView.goForward() }) { Image(systemName: "chevron.right").frame(maxWidth: .infinity) }
                        Button(action: { manager.translateCurrentPageToVietnamese() }) { Image(systemName: "character.book.closed.fill").foregroundColor(.teal).frame(maxWidth: .infinity) }
                        Button(action: { manager.summarizeWithAI() }) { Image(systemName: "sparkles").foregroundColor(.purple).frame(maxWidth: .infinity) }
                        Button(action: { showTools.toggle() }) { Image(systemName: "slider.horizontal.3").foregroundColor(.blue).frame(maxWidth: .infinity) }
                        Button(action: { showTabs.toggle() }) {
                            ZStack {
                                Image(systemName: "square")
                                Text("\(manager.tabs.count)").font(.system(size: 10, weight: .bold))
                            }.frame(maxWidth: .infinity)
                        }
                        Button(action: { manager.burnAllData() }) { Image(systemName: "flame.fill").foregroundColor(.red).frame(maxWidth: .infinity) }
                    }
                    .font(.system(size: 18)).padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.35), lineWidth: 0.8))
                    .cornerRadius(24)
                    .shadow(color: .black.opacity(0.22), radius: 12, y: 6)
                    .padding(.horizontal, 12).padding(.bottom, 4)
                }
            }
            .ignoresSafeArea(.keyboard)
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: manager.isCompactBar)
        }
        .sheet(isPresented: $showTools) { ToolsSheetView(manager: manager, showTools: $showTools, showBookmarks: $showBookmarks, showDownloads: $showDownloads, showHistory: $showHistory) }
        .sheet(isPresented: $showBookmarks) { BookmarksSheetView(manager: manager, showBookmarks: $showBookmarks) }
        .sheet(isPresented: $showDownloads) { DownloadsSheetView(manager: manager, showDownloads: $showDownloads) }
        .sheet(isPresented: $showHistory) { HistorySheetView(manager: manager, showHistory: $showHistory) }
        .sheet(isPresented: $showTabs) { TabsSheetView(manager: manager, showTabs: $showTabs) }
    }
}
