import SwiftUI
import WebKit

struct PlayerWebSheet: View {
    let target: WatchTarget
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var adBlocker: AdBlocker
    @State private var isLoading = true

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            AdFreePlayerWebView(
                url: target.watchURL,
                contentRuleList: adBlocker.contentRuleList,
                antiAdScript: adBlocker.makeAntiAdUserScript(),
                isLoading: $isLoading
            )
            .ignoresSafeArea(edges: .bottom)

            // Compact top bar for closing / title
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.down")
                        Text("Back")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(target.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text("\(target.subtitle) · Ad-Free")
                        .font(.caption2)
                        .foregroundColor(.green)
                }

                Spacer()

                if isLoading {
                    ProgressView()
                        .tint(.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0.85), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}

struct AdFreePlayerWebView: UIViewRepresentable {
    let url: URL
    let contentRuleList: WKContentRuleList?
    let antiAdScript: WKUserScript
    @Binding var isLoading: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true

        let ucc = WKUserContentController()
        ucc.addUserScript(antiAdScript)
        if let ruleList = contentRuleList {
            ucc.add(ruleList)
        }
        config.userContentController = ucc

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.customUserAgent = "Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        @Binding var isLoading: Bool

        init(isLoading: Binding<Bool>) {
            _isLoading = isLoading
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading = false
            webView.evaluateJavaScript("try{sessionStorage.setItem('bingr_ads_off','1');}catch(e){}", completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading = false
        }

        // Block external ad redirects & popups
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let host = (url.host ?? "").lowercased()
            let blockedHosts = ["droppytutto.com", "serapiscossie.com", "popads.net", "popcash.net", "adsterra.com", "propellerads.com", "exoclick.com", "hilltopads.net"]
            if blockedHosts.contains(where: { host.contains($0) }) {
                decisionHandler(.cancel)
                return
            }
            // Block target=_blank popup navigations
            if navigationAction.targetFrame == nil {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            // Suppress all popup windows
            return nil
        }
    }
}
