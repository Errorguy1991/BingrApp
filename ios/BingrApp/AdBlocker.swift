import Foundation
import WebKit
import NetworkExtension

@MainActor
final class AdBlocker: ObservableObject {
    static let shared = AdBlocker()

    @Published private(set) var contentRuleList: WKContentRuleList?
    @Published var ublockProfileKey: String = "maximum-lesson-siren-normal"
    @Published var dnsStatusText: String = "uBlockDNS Ready (maximum-lesson-siren-normal)"

    private init() {
        compileRules()
    }

    var ublockDoHURL: String {
        let key = ublockProfileKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return "https://ublockdns.com/\(key.isEmpty ? "maximum-lesson-siren-normal" : key)"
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
            blockRule(".*popads\\.net.*"),
            blockRule(".*popcash\\.net.*"),
            blockRule(".*propellerads\\.com.*"),
            blockRule(".*adsterra\\.com.*"),
            blockRule(".*exoclick\\.com.*"),
            blockRule(".*juicyads\\.com.*"),
            blockRule(".*hilltopads\\.net.*"),
            blockRule(".*onclickalgo\\.com.*"),
            blockRule(".*adsco\\.re.*"),
            blockRule(".*mc\\.yandex\\.ru.*")
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: rules),
              let json = String(data: data, encoding: .utf8) else { return }

        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "BingrAdBlockerRules",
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
            // Block popup/popunder windows
            window.open = function() { return null; };
            // Suppress ad overlay clicks
            const origCreate = document.createElement.bind(document);
            document.createElement = function(tag) {
                const el = origCreate(tag);
                if (typeof tag === 'string' && tag.toLowerCase() === 'script') {
                    const origSet = el.setAttribute.bind(el);
                    el.setAttribute = function(k, v) {
                        if (k === 'src' && typeof v === 'string' && /droppytutto|serapiscossie|popads|adsterra|propeller/i.test(v)) {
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

    func applySystemDNS() {
        guard #available(iOS 14.0, *) else { return }
        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { [weak self] error in
            guard let self = self else { return }
            if let error = error {
                Task { @MainActor in
                    self.dnsStatusText = "DNS load note: \(error.localizedDescription)"
                }
                return
            }
            let doh = NEDNSOverHTTPSSettings(servers: ["1.1.1.1", "1.0.0.1"])
            doh.serverURL = URL(string: self.ublockDoHURL)
            manager.dnsSettings = doh
            manager.localizedDescription = "Bingr uBlockDNS (\(self.ublockProfileKey))"
            manager.saveToPreferences { saveError in
                Task { @MainActor in
                    if let saveError = saveError {
                        self.dnsStatusText = "In-app blocker active (System DNS requires paid entitlement: \(saveError.localizedDescription))"
                    } else {
                        self.dnsStatusText = "uBlockDNS Active: \(self.ublockDoHURL)"
                    }
                }
            }
        }
    }
}
