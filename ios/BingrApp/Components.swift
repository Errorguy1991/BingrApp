import SwiftUI
import AVFoundation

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

/// Native AVPlayer looping video layer for Hero Banner (direct IMDb MP4/HLS from api.bingr.ac)
struct HeroVideoPlayerView: UIViewRepresentable {
    let url: URL
    let isMuted: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PlayerLayerView {
        let view = PlayerLayerView()
        context.coordinator.configure(view: view, url: url, isMuted: isMuted)
        return view
    }

    func updateUIView(_ uiView: PlayerLayerView, context: Context) {
        context.coordinator.update(view: uiView, url: url, isMuted: isMuted)
    }

    static func dismantleUIView(_ uiView: PlayerLayerView, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class PlayerLayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    final class Coordinator {
        private var player: AVPlayer?
        private var currentURL: URL?
        private var loopObserver: NSObjectProtocol?

        func configure(view: PlayerLayerView, url: URL, isMuted: Bool) {
            currentURL = url
            let item = AVPlayerItem(url: url)
            let p = AVPlayer(playerItem: item)
            p.isMuted = isMuted
            p.actionAtItemEnd = .none
            view.playerLayer.player = p
            view.playerLayer.videoGravity = .resizeAspectFill
            view.backgroundColor = .clear

            loopObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { _ in
                p.seek(to: .zero)
                p.play()
            }

            p.play()
            self.player = p
        }

        func update(view: PlayerLayerView, url: URL, isMuted: Bool) {
            if currentURL != url {
                teardown()
                configure(view: view, url: url, isMuted: isMuted)
            } else {
                player?.isMuted = isMuted
            }
        }

        func teardown() {
            if let obs = loopObserver {
                NotificationCenter.default.removeObserver(obs)
                loopObserver = nil
            }
            player?.pause()
            player = nil
            currentURL = nil
        }
    }
}

struct PosterCard: View {
    let item: MediaItem
    var rank: Int? = nil

    var body: some View {
        Group {
            if let rank = rank {
                // Trending Right Now: big bold rank number tucked behind bottom-left of poster (matching bingr.ac)
                HStack(alignment: .bottom, spacing: -18) {
                    Text("\(rank)")
                        .font(.system(size: 104, weight: .black, design: .default))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.6), radius: 6)
                        .offset(y: 12)
                        .zIndex(0)

                    posterImage
                        .zIndex(1)
                }
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    posterImage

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
    }

    private var posterImage: some View {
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
    }
}

struct SectionHeaderRow: View {
    let title: String
    var onViewAll: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundColor(.white)
            Spacer()
            if let onViewAll = onViewAll {
                Button(action: onViewAll) {
                    HStack(spacing: 4) {
                        Text("View all")
                        Image(systemName: "arrow.right")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(.white.opacity(0.65))
                }
            }
        }
        .padding(.horizontal, 20)
    }
}

struct MediaCarouselRow: View {
    let title: String
    let items: [MediaItem]
    var ranked: Bool = false
    var onViewAll: (() -> Void)? = nil
    let onSelect: (MediaItem) -> Void

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeaderRow(title: title, onViewAll: onViewAll)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: ranked ? 18 : 14) {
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

struct StudioCarouselRow: View {
    let studios: [StudioItem]
    let onSelect: (StudioItem) -> Void
    var onViewAll: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderRow(title: "Studios", onViewAll: onViewAll)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(studios) { studio in
                        Button {
                            onSelect(studio)
                        } label: {
                            VStack(spacing: 2) {
                                Text(studio.name)
                                    .font(.title3.weight(.heavy))
                                    .foregroundColor(studio.accentColor)
                                if let sub = studio.subtitle {
                                    Text(sub)
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(.white.opacity(0.85))
                                }
                            }
                            .frame(width: 220, height: 118)
                            .background(Color(red: 22/255, green: 24/255, blue: 30/255), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

struct TileCarouselRow: View {
    let title: String
    let tiles: [CategoryTile]
    var onViewAll: (() -> Void)? = nil
    let onSelect: (CategoryTile) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderRow(title: title, onViewAll: onViewAll)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(tiles) { tile in
                        Button {
                            onSelect(tile)
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                LinearGradient(colors: tile.colors, startPoint: .topLeading, endPoint: .bottomTrailing)

                                if let icon = tile.icon {
                                    HStack {
                                        Spacer()
                                        Image(systemName: icon)
                                            .font(.system(size: 54, weight: .bold))
                                            .foregroundColor(.white.opacity(0.14))
                                            .padding(.trailing, 14)
                                    }
                                    .frame(maxHeight: .infinity)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tile.title)
                                        .font(.headline.bold())
                                        .foregroundColor(.white)
                                    if let sub = tile.subtitle {
                                        Text(sub)
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.75))
                                    }
                                }
                                .padding(14)
                            }
                            .frame(width: 220, height: 118)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

struct HeroBannerView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let items: [MediaItem]
    let heroLogos: [Int: String]
    let heroTrailers: [Int: URL]
    let onWatch: (MediaItem) -> Void
    let onDetails: (MediaItem) -> Void
    @State private var currentIndex = 0
    @State private var isMuted = true

    private var heroHeight: CGFloat {
        sizeClass == .regular ? 520 : 440
    }

    var body: some View {
        if !items.isEmpty {
            GeometryReader { geo in
                TabView(selection: $currentIndex) {
                    ForEach(Array(items.prefix(6).enumerated()), id: \.element.id) { idx, item in
                        heroSlide(item, width: geo.size.width, isActive: idx == currentIndex)
                            .tag(idx)
                    }
                }
                .frame(width: geo.size.width, height: heroHeight)
                .tabViewStyle(.page(indexDisplayMode: .automatic))
            }
            .frame(height: heroHeight)
        }
    }

    private func heroSlide(_ item: MediaItem, width: CGFloat, isActive: Bool) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(urlString: item.backdropOriginal ?? item.backdrop ?? item.poster) {
                Rectangle().fill(Color.white.opacity(0.05))
            }
            .frame(width: width, height: heroHeight)
            .clipped()

            if isActive, let trailerURL = heroTrailers[item.id] {
                HeroVideoPlayerView(url: trailerURL, isMuted: isMuted)
                    .frame(width: width, height: heroHeight)
                    .clipped()
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.35), .black.opacity(0.85), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: width, height: heroHeight)

            LinearGradient(
                colors: [.black.opacity(0.75), .black.opacity(0.2), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: width, height: heroHeight)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    if let logoUrl = heroLogos[item.id], !logoUrl.lowercased().hasSuffix(".svg") {
                        RemoteImage(urlString: logoUrl, contentMode: .fit) {
                            heroTitleText(item.title)
                        }
                        .frame(maxWidth: min(width - 80, sizeClass == .regular ? 340 : 240), maxHeight: sizeClass == .regular ? 110 : 80, alignment: .leading)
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
                            .frame(maxWidth: min(width - 80, 520), alignment: .leading)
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

                Spacer(minLength: 8)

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
            .frame(width: max(0, width - (sizeClass == .regular ? 56 : 36)), alignment: .leading)
            .padding(.horizontal, sizeClass == .regular ? 28 : 18)
            .padding(.bottom, 38)
        }
        .frame(width: width, height: heroHeight)
        .clipped()
    }

    private func heroTitleText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: sizeClass == .regular ? 36 : 26, weight: .bold, design: .default))
            .foregroundColor(.white)
            .lineLimit(2)
            .shadow(color: .black.opacity(0.6), radius: 8)
    }
}

enum BingrCatalog {
    static let studios: [StudioItem] = [
        StudioItem(name: "hotstar", subtitle: "specials", accentColor: Color(red: 56/255, green: 189/255, blue: 248/255), networkId: 3919),
        StudioItem(name: "Disney+", subtitle: nil, accentColor: .white, networkId: 2739),
        StudioItem(name: "HBO max", subtitle: nil, accentColor: .white, networkId: 3186),
        StudioItem(name: "Netflix", subtitle: nil, accentColor: Color(red: 229/255, green: 9/255, blue: 20/255), networkId: 213),
        StudioItem(name: "Prime Video", subtitle: nil, accentColor: Color(red: 0/255, green: 168/255, blue: 225/255), networkId: 1024),
        StudioItem(name: "Apple TV+", subtitle: nil, accentColor: .white, networkId: 2552),
        StudioItem(name: "Paramount+", subtitle: nil, accentColor: Color(red: 0/255, green: 100/255, blue: 255/255), networkId: 4330),
        StudioItem(name: "Hulu", subtitle: nil, accentColor: Color(red: 28/255, green: 231/255, blue: 131/255), networkId: 453)
    ]

    static let genres: [CategoryTile] = [
        CategoryTile(title: "Romance", subtitle: nil, colors: [Color(red: 145/255, green: 62/255, blue: 72/255), Color(red: 60/255, green: 25/255, blue: 32/255)], icon: "heart.fill", filter: BrowseFilter(title: "Romance", mediaType: "movie", genreId: 10749)),
        CategoryTile(title: "Drama", subtitle: nil, colors: [Color(red: 45/255, green: 104/255, blue: 108/255), Color(red: 20/255, green: 48/255, blue: 52/255)], icon: "theatermasks.fill", filter: BrowseFilter(title: "Drama", mediaType: "movie", genreId: 18)),
        CategoryTile(title: "Family", subtitle: nil, colors: [Color(red: 106/255, green: 94/255, blue: 54/255), Color(red: 45/255, green: 40/255, blue: 22/255)], icon: "figure.2.and.child.holdinghands", filter: BrowseFilter(title: "Family", mediaType: "movie", genreId: 10751)),
        CategoryTile(title: "Action", subtitle: nil, colors: [Color(red: 140/255, green: 46/255, blue: 36/255), Color(red: 52/255, green: 18/255, blue: 16/255)], icon: "flame.fill", filter: BrowseFilter(title: "Action", mediaType: "movie", genreId: 28)),
        CategoryTile(title: "Comedy", subtitle: nil, colors: [Color(red: 148/255, green: 104/255, blue: 32/255), Color(red: 58/255, green: 38/255, blue: 12/255)], icon: "face.smiling.fill", filter: BrowseFilter(title: "Comedy", mediaType: "movie", genreId: 35)),
        CategoryTile(title: "Sci-Fi", subtitle: nil, colors: [Color(red: 46/255, green: 68/255, blue: 142/255), Color(red: 18/255, green: 24/255, blue: 62/255)], icon: "sparkles", filter: BrowseFilter(title: "Sci-Fi", mediaType: "movie", genreId: 878)),
        CategoryTile(title: "Horror", subtitle: nil, colors: [Color(red: 78/255, green: 24/255, blue: 42/255), Color(red: 22/255, green: 8/255, blue: 14/255)], icon: "moon.stars.fill", filter: BrowseFilter(title: "Horror", mediaType: "movie", genreId: 27)),
        CategoryTile(title: "Thriller", subtitle: nil, colors: [Color(red: 44/255, green: 56/255, blue: 72/255), Color(red: 18/255, green: 22/255, blue: 30/255)], icon: "eye.fill", filter: BrowseFilter(title: "Thriller", mediaType: "movie", genreId: 53)),
        CategoryTile(title: "Crime", subtitle: nil, colors: [Color(red: 68/255, green: 42/255, blue: 86/255), Color(red: 26/255, green: 16/255, blue: 34/255)], icon: "shield.fill", filter: BrowseFilter(title: "Crime", mediaType: "movie", genreId: 80))
    ]

    static let languages: [CategoryTile] = [
        CategoryTile(title: "English", subtitle: "Hollywood & Global", colors: [Color(red: 106/255, green: 60/255, blue: 46/255), Color(red: 40/255, green: 24/255, blue: 20/255)], icon: "globe.americas.fill", filter: BrowseFilter(title: "English", mediaType: "movie", language: "en")),
        CategoryTile(title: "日本", subtitle: "Japanese", colors: [Color(red: 108/255, green: 94/255, blue: 54/255), Color(red: 42/255, green: 36/255, blue: 22/255)], icon: "sparkles.tv", filter: BrowseFilter(title: "Japanese", mediaType: "tv", language: "ja")),
        CategoryTile(title: "한국어", subtitle: "Korean", colors: [Color(red: 54/255, green: 50/255, blue: 86/255), Color(red: 22/255, green: 20/255, blue: 38/255)], icon: "film", filter: BrowseFilter(title: "Korean", mediaType: "tv", language: "ko")),
        CategoryTile(title: "हिन्दी", subtitle: "Hindi", colors: [Color(red: 42/255, green: 84/255, blue: 92/255), Color(red: 16/255, green: 34/255, blue: 40/255)], icon: "music.note.tv", filter: BrowseFilter(title: "Hindi", mediaType: "movie", language: "hi")),
        CategoryTile(title: "Español", subtitle: "Spanish", colors: [Color(red: 122/255, green: 48/255, blue: 48/255), Color(red: 48/255, green: 18/255, blue: 18/255)], icon: "globe.europe.africa.fill", filter: BrowseFilter(title: "Spanish", mediaType: "movie", language: "es"))
    ]

    static let sports: [CategoryTile] = [
        CategoryTile(title: "Cricket", subtitle: nil, colors: [Color(red: 98/255, green: 88/255, blue: 48/255), Color(red: 36/255, green: 32/255, blue: 18/255)], icon: "cricket.ball.fill", webURL: URL(string: "https://bingr.ac/sports")),
        CategoryTile(title: "Football", subtitle: nil, colors: [Color(red: 52/255, green: 86/255, blue: 98/255), Color(red: 20/255, green: 36/255, blue: 42/255)], icon: "soccerball", webURL: URL(string: "https://bingr.ac/sports")),
        CategoryTile(title: "Badminton", subtitle: nil, colors: [Color(red: 38/255, green: 92/255, blue: 98/255), Color(red: 16/255, green: 40/255, blue: 44/255)], icon: "figure.badminton", webURL: URL(string: "https://bingr.ac/sports")),
        CategoryTile(title: "Formula 1", subtitle: nil, colors: [Color(red: 128/255, green: 36/255, blue: 36/255), Color(red: 46/255, green: 12/255, blue: 12/255)], icon: "flag.checkered", webURL: URL(string: "https://bingr.ac/sports"))
    ]
}
