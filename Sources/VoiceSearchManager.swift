name: ProBrowser
options:
  bundleIdPrefix: com.pro
targets:
  ProBrowser:
    type: application
    platform: iOS
    deploymentTarget: "16.0"
    sources:
      - Sources
      - Assets.xcassets
    info:
      path: Info.plist
      properties:
        UIApplicationSceneManifest:
          UIApplicationSupportsMultipleScenes: false
        UILaunchScreen:
          UIColorName: SystemBackgroundColor
        UIRequiresFullScreen: false
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
          - UIInterfaceOrientationLandscapeLeft
          - UIInterfaceOrientationLandscapeRight
        NSFaceIDUsageDescription: "Xác thực FaceID để mở trình duyệt bảo mật"
        NSMicrophoneUsageDescription: "Sử dụng Micro để tìm kiếm bằng giọng nói"
        NSSpeechRecognitionUsageDescription: "Nhận diện giọng nói tiếng Việt để tìm kiếm nhanh"
        UIBackgroundModes:
          - audio
        NSAppTransportSecurity:
          NSAllowsArbitraryLoads: false
    settings:
      base:
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        PRODUCT_BUNDLE_IDENTIFIER: com.pro.browser.ultra
        MARKETING_VERSION: "5.2"
        CURRENT_PROJECT_VERSION: "7"
