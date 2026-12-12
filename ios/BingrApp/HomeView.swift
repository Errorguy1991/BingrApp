import SwiftUI

struct HomeView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let filterMode: String // "all", "movie", "tv", "anime"
    let onSelect: (MediaItem) -> Void
    let onWatch: (MediaItem) -> Void
    var onOpenSearch: (() -> Void)? = nil

    @State private var heroItems: [MediaItem] = []
    @State private var heroLogos: [Int: String] = [:]
    @State private var heroTrailers: [Int: String] = [:]
    @State private var trendingMovies: [MediaItem] = []
    @State private var popularTV: [MediaItem] = []
    @State private var animeItems: [MediaItem] = []
    @State private var actionItems: [MediaItem] = []
    @State private var scifiItems: [MediaItem] = []
    @State private var comedyItems: [MediaItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    if isLoading && heroItems.isEmpty {
                        ProgressView("Loading Bingr...")
                            .tint(.white)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 420)
                    } else if let errorMessage = errorMessage, heroItems.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.largeTitle)
                                .foregroundColor(.white.opacity(0.7))
                            Text(errorMessage)
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.8))
                            Button("Retry") {
                                Task { await loadData() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            .foregroundColor(.black)
                        }
                        .frame(maxWidth: .infinity, minHeight: 420)
                    } else {
                        HeroBannerView(
                            items: heroItems,
                            heroLogos: heroLogos,
                            heroTrailers: heroTrailers,
                            onWatch: onWatch,
                            onDetails: onSelect
                        )

                        if filterMode == "all" || filterMode == "movie" {
                            MediaCarouselRow(title: "Trending Right Now", items: trendingMovies, ranked: true, onSelect: onSelect)
                            MediaCarouselRow(title: "Action & Adventure", items: actionItems, onSelect: onSelect)
                            MediaCarouselRow(title: "Comedy Hits", items: comedyItems, onSelect: onSelect)
                        }

                        if filterMode == "all" || filterMode == "tv" {
                            MediaCarouselRow(title: "Popular TV Shows", items: popularTV, ranked: filterMode == "tv", onSelect: onSelect)
                            MediaCarouselRow(title: "Sci-Fi & Fantasy", items: scifiItems, onSelect: onSelect)
                        }

                        if filterMode == "all" || filterMode == "anime" {
                            MediaCarouselRow(title: "Anime & Animation", items: animeItems, ranked: filterMode == "anime", onSelect: onSelect)
                        }
                    }
                }
                .padding(.bottom, 48)
            }
            .ignoresSafeArea(.container, edges: .top)
            .background(Color.black)
            .refreshable {
                await loadData()
            }

            // iPhone Mobile Top Overlay Header (matching bingr.ac mobile)
            if sizeClass == .compact {
                HStack {
                    BingrLogoMark(size: 32)
                    Spacer()
                    if let onOpenSearch = onOpenSearch {
                        Button(action: onOpenSearch) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .background(
                    LinearGradient(
                        colors: [.black.opacity(0.75), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .top)
                )
            }
        }
        .task(id: filterMode) {
            await loadData()
        }
    }

    private func loadData() async {
        isLoading = true
        errorMessage = nil
        do {
            async let movies = BingrAPI.shared.discover(type: "movie")
            async let tv = BingrAPI.shared.discover(type: "tv")
            async let anime = BingrAPI.shared.discover(type: "tv", genre: 16)
            async let action = BingrAPI.shared.discover(type: "movie", genre: 28)
            async let scifi = BingrAPI.shared.discover(type: "tv", genre: 10765)
            async let comedy = BingrAPI.shared.discover(type: "movie", genre: 35)

            let (m, t, an, ac, sf, co) = try await (movies, tv, anime, action, scifi, comedy)
            trendingMovies = m
            popularTV = t
            animeItems = an
            actionItems = ac
            scifiItems = sf
            comedyItems = co

            switch filterMode {
            case "movie": heroItems = m
            case "tv": heroItems = t
            case "anime": heroItems = an
            default: heroItems = Array((m.prefix(3) + t.prefix(3)))
            }

            // Fetch title logos + trailers for the hero slides
            let slides = Array(heroItems.prefix(6))
            Task {
                for item in slides {
                    if let detail = try? await BingrAPI.shared.details(type: item.mediaType, id: item.id) {
                        await MainActor.run {
                            if let logo = detail.logo, !logo.isEmpty {
                                heroLogos[item.id] = logo
                            }
                            if let key = detail.trailer?.key, !key.isEmpty {
                                heroTrailers[item.id] = key
                            }
                        }
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
