import WebKit

class AdBlockEngine {
    static let blockRules = """
    [
        {"trigger": {"url-filter": ".*doubleclick\\\\.net.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*googlesyndication\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*googleadservices\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*google-analytics\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*googletagmanager\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*connect\\\\.facebook\\\\.net.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*analytics\\\\.tiktok\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*adnxs\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*popads\\\\.net.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*popcash\\\\.net.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*exoclick\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*mgid\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*taboola\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*outbrain\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*yandex\\\\.ru/ads.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*criteo\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*hotjar\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*scorecardresearch\\\\.com.*"}, "action": {"type": "block"}},
        {"trigger": {"url-filter": ".*", "resource-type": ["popup"]}, "action": {"type": "block"}}
    ]
    """
    
    static func applyRules(to webView: WKWebView) {
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "ProUltraShieldRules",
            encodedContentRuleList: blockRules
        ) { ruleList, _ in
            if let list = ruleList {
                webView.configuration.userContentController.add(list)
            }
        }
    }
}
