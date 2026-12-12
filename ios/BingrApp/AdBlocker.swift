import Foundation
import WebKit
import UIKit

@MainActor
final class AdBlocker: ObservableObject {
    static let shared = AdBlocker()

    @Published private(set) var contentRuleList: WKContentRuleList?
    @Published var ublockProfileKey: String = "maximum-lesson-siren-normal"
    @Published var statusMessage: String = "In-App Ad & Popup Blocker Active"

    private init() {
        compileRules()
    }

    var ublockDoHURL: String {
        let key = ublockProfileKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return "https://dns.ublockdns.com/\(key.isEmpty ? "maximum-lesson-siren-normal" : key)"
    }

    func copyProfileKey() {
        UIPasteboard.general.string = ublockProfileKey
        statusMessage = "Copied '\(ublockProfileKey)' — paste in uBlockDNS to download .mobileconfig"
    }

    func compileRules() {
        let rules: [[String: Any]] = [
            // Bingr ad injectors & analytics
            blockRule(".*tr\\.droppytutto\\.com.*"),
            blockRule(".*ae\\.serapiscossie\\.com.*"),
            blockRule(".*bingr\\.ac/api/ads.*"),
            blockRule(".*bingr\\.ac/u/script\\.js.*"),
            blockRule(".*bingr\\.ac/u/api/send.*"),
            blockRule(".*static\\.cloudflareinsights\\.com.*"),
            // Common ad & popunder networks
            blockRule(".*doubleclick\\.net.*"),
            blockRule(".*googlesyndication\\.com.*"),
            blockRule(".*googleadservices\\.com.*"),
            blockRule(".*googletagmanager\\.com.*"),
            blockRule(".*popads\\.net.*"),
            blockRule(".*popcash\\.net.*"),
            blockRule(".*propellerads\\.com.*"),
            blockRule(".*adsterra\\.com.*"),
            blockRule(".*exoclick\\.com.*"),
            blockRule(".*juicyads\\.com.*"),
            blockRule(".*hilltopads\\.net.*"),
            blockRule(".*onclickalgo\\.com.*"),
            blockRule(".*adsco\\.re.*"),
            blockRule(".*mc\\.yandex\\.ru.*"),
            blockRule(".*acscdn\\.com.*"),
            blockRule(".*betterbanners\\.org.*")
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else { return }

        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "BingrAdBlockerRulesV2",
            encodedContentRuleList: json
        ) { [weak self] list, error in
            if let error = error {
                print("[AdBlocker] Compile error: \(error)")
            }
            Task { @MainActor in
                self?.contentRuleList = list
            }
        }
    }

    private func blockRule(_ urlFilter: String) -> [String: Any] {
        [
            "trigger": ["url-filter": urlFilter],
            "action": ["type": "block"]
        ]
    }

    func makeAntiAdUserScript() -> WKUserScript {
        let js = """
        (function() {
            try { sessionStorage.setItem('bingr_ads_off', '1'); } catch (e) {}
            try { localStorage.setItem('bingr_ads_off', '1'); } catch (e) {}
            window.open = function() { return null; };
            const origCreate = document.createElement.bind(document);
            document.createElement = function(tag) {
                const el = origCreate(tag);
                if (typeof tag === 'string' && tag.toLowerCase() === 'script') {
                    const origSet = el.setAttribute.bind(el);
                    el.setAttribute = function(k, v) {
                        if (k === 'src' && typeof v === 'string' && /droppytutto|serapiscossie|popads|adsterra|propeller|acscdn|exoclick/i.test(v)) {
                            return;
                        }
                        return origSet(k, v);
                    };
                }
                return el;
            };
        })();
        """
        return WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }
}
