import SwiftUI
import WebKit

/// Exact Bingr website logo cropped from bingr.ac
struct BingrLogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        Image("BingrLogo")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}

/// Auto-playing muted looping trailer background for Hero Banner
struct HeroTrailerWebView: UIViewRepresentable {
    let youtubeKey: String
    let isMuted: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isUserInteractionEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.backgroundColor = .clear
        context.coordinator.loadedKey = youtubeKey
        context.coordinator.lastMuted = isMuted
        loadEmbed(into: webView, key: youtubeKey, muted: isMuted)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.loadedKey != youtubeKey {
            context.coordinator.loadedKey = youtubeKey
            context.coordinator.lastMuted = isMuted
            loadEmbed(into: webView, key: youtubeKey, muted: isMuted)
        } else if context.coordinator.lastMuted != isMuted {
            context.coordinator.lastMuted = isMuted
            let fn = isMuted ? "mute" : "unMute"
            let js = "document.querySelector('iframe')?.contentWindow?.postMessage('{\"event\":\"command\",\"func\":\"\(fn)\",\"args\":\"\"}','*');"
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func loadEmbed(into webView: WKWebView, key: String, muted: Bool) {
        let m = muted ? 1 : 0
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
        <style>html,body{margin:0;padding:0;width:100%;height:100%;background:#000;overflow:hidden}
        iframe{position:absolute;top:50%;left:50%;width:177.78vh;height:100vh;min-width:100%;min-height:56.25vw;transform:translate(-50%,-50%) scale(1.12);border:0;pointer-events:none}</style>
        </head><body>
        <iframe src="https://www.youtube.com/embed/\(key)?autoplay=1&mute=\(m)&controls=0&loop=1&playlist=\(key)&playsinline=1&enablejsapi=1&modestbranding=1&rel=0&showinfo=0&iv_load_policy=3" allow="autoplay; encrypted-media"></iframe>
        </body></html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
    }

    final class Coordinator {
        var loadedKey: String = ""
        var lastMuted: Bool = true
    }
}

struct PosterCard: View {
    let item: MediaItem
    var rank: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                RemoteImage(urlString: item.poster) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            Image(systemName: "film")
                                .font(.title3)
                                .foregroundColor(.white.opacity(0.22))
                        )
                }
                .frame(width: 146, height: 219)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )

                if let rank = rank {
                    Text("#\(rank)")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.75), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                        .padding(8)
                }
            }

            Text(item.title)
                .font(.caption.weight(.semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .font(.system(size: 9))
                    .foregroundColor(.yellow)
                Text(item.displayRating)
                if let yr = item.year, !yr.isEmpty {
                    Text("· \(yr)")
                }
                Text("· \(item.displayType)")
            }
            .font(.caption2)
            .foregroundColor(.white.opacity(0.55))
            .lineLimit(1)
        }
        .frame(width: 146)
    }
}

struct MediaCarouselRow: View {
    let title: String
    let items: [MediaItem]
    var ranked: Bool = false
    let onSelect: (MediaItem) -> Void

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(title)
                        .font(.title3.bold())
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 14) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                            Button {
                                onSelect(item)
                            } label: {
                                PosterCard(item: item, rank: ranked && idx < 10 ? idx + 1 : nil)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}

struct HeroBannerView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let items: [MediaItem]
    let heroLogos: [Int: String]
    let heroTrailers: [Int: String]
    let onWatch: (MediaItem) -> Void
    let onDetails: (MediaItem) -> Void
    @State private var currentIndex = 0
    @State private var isMuted = true

    private var heroHeight: CGFloat {
        sizeClass == .regular ? 520 : 430
    }

    var body: some View {
        if !items.isEmpty {
            TabView(selection: $currentIndex) {
                ForEach(Array(items.prefix(6).enumerated()), id: \.element.id) { idx, item in
                    heroSlide(item, isActive: idx == currentIndex)
                        .tag(idx)
                }
            }
            .frame(height: heroHeight)
            .tabViewStyle(.page(indexDisplayMode: .automatic))
        }
    }

    private func heroSlide(_ item: MediaItem, isActive: Bool) -> some View {
        ZStack(alignment: .bottomLeading) {
            // Backdrop image underneath
            RemoteImage(urlString: item.backdropOriginal ?? item.backdrop ?? item.poster) {
                Rectangle().fill(Color.white.opacity(0.05))
            }
            .frame(maxWidth: .infinity)
            .frame(height: heroHeight)
            .clipped()

            // Auto-playing trailer video on top of backdrop when active
            if isActive, let trailerKey = heroTrailers[item.id], !trailerKey.isEmpty {
                HeroTrailerWebView(youtubeKey: trailerKey, isMuted: isMuted)
                    .frame(maxWidth: .infinity)
                    .frame(height: heroHeight)
                    .clipped()
                    .opacity(0.9)
            }

            // Bottom-up & left-to-right cinematic scrim matching bingr.ac
            LinearGradient(
                colors: [.clear, .black.opacity(0.35), .black.opacity(0.85), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            LinearGradient(
                colors: [.black.opacity(0.75), .black.opacity(0.2), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )

            // Bottom content + right Mute toggle
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    if let logoUrl = heroLogos[item.id], !logoUrl.lowercased().hasSuffix(".svg") {
                        RemoteImage(urlString: logoUrl, contentMode: .fit) {
                            heroTitleText(item.title)
                        }
                        .frame(maxWidth: sizeClass == .regular ? 340 : 240, maxHeight: sizeClass == .regular ? 110 : 80, alignment: .leading)
                    } else {
                        heroTitleText(item.title)
                    }

                    HStack(spacing: 10) {
                        Text(item.displayType.uppercased())
                            .font(.caption2.bold())
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.12), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                        Label(item.displayRating, systemImage: "star.fill")
                            .font(.caption.bold())
                            .foregroundColor(.yellow)
                        if let yr = item.year, !yr.isEmpty {
                            Text(yr)
                                .font(.caption.weight(.medium))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .foregroundColor(.white)

                    if let ov = item.overview, !ov.isEmpty {
                        Text(ov)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.78))
                            .lineLimit(2)
                            .frame(maxWidth: 520, alignment: .leading)
                    }

                    HStack(spacing: 12) {
                        Button {
                            onWatch(item)
                        } label: {
                            Label("Watch Now", systemImage: "play.fill")
                                .font(.subheadline.bold())
                                .foregroundColor(.black)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 11)
                                .background(Color.white, in: Capsule())
                        }

                        Button {
                            onDetails(item)
                        } label: {
                            Label("See More", systemImage: "info.circle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .background(Color.black.opacity(0.45), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                        }
                    }
                    .padding(.top, 2)
                }

                Spacer()

                if heroTrailers[item.id] != nil {
                    Button {
                        isMuted.toggle()
                    } label: {
                        Image(systemName: isMuted ? "speaker.slash" : "speaker.wave.2")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.5), in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal, sizeClass == .regular ? 28 : 18)
            .padding(.bottom, 34)
        }
    }

    private func heroTitleText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: sizeClass == .regular ? 36 : 28, weight: .bold, design: .default))
            .foregroundColor(.white)
            .lineLimit(2)
            .shadow(color: .black.opacity(0.6), radius: 8)
    }
}
