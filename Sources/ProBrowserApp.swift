import SwiftUI
import LocalAuthentication
import AVFoundation
import WebKit

@main
struct ProBrowserApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var isUnlocked = false
    
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    
    var body: some Scene {
        WindowGroup {
            if isUnlocked {
                ContentView()
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 65))
                        .foregroundColor(.blue)
                    Text("ProBrowser Ultra Đã Khóa")
                        .font(.title2).bold()
                    Button("Mở khóa bằng FaceID / Mật mã") {
                        authenticate()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .onAppear(perform: authenticate)
            }
        }
        .onChange(of: scenePhase) { newPhase in
            // Tự động đốt sạch dấu vết khi thoát hẳn ứng dụng
            if newPhase == .background {
                WKWebsiteDataStore.default().removeData(
                    ofTypes: [WKWebsiteDataTypeCookies, WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache],
                    modifiedSince: Date(timeIntervalSince1970: 0)
                ) {}
            }
        }
    }
    
    func authenticate() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Mở khóa trình duyệt bảo mật") { success, _ in
                DispatchQueue.main.async {
                    if success { isUnlocked = true }
                }
            }
        } else {
            isUnlocked = true
        }
    }
}
