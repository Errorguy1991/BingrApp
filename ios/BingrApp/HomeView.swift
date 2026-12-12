import SwiftUI

struct HomeView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let filterMode: String // "all", "movie", "tv", "anime"
    let onSelect: (MediaItem) -> Void
    let onWatch: (MediaItem) -> Void
    var onOpenSearch: (() -> Void)? = nil
    var onBrowseFilter: ((BrowseFilter) -> Void)? = nil
    var onOpenWeb: ((String, URL) -> Void)? = nil

    @State private var heroItems: [MediaItem] = []
    @State private var heroLogos: [Int: String] = [:]
    @State private var heroTrailers: [Int: URL] = [:]
    @State private var trendingMovies: [MediaItem] = []
    @State private var newMovies: [MediaItem] = []
    @State private var popularTV: [MediaItem] = []
    @State private var topRatedTV: [MediaItem] = []
    @State private var animeItems: [MediaItem] = []
    @State private var actionItems: [MediaItem] = []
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

                        if filterMode == "all" {
                            MediaCarouselRow(
                                title: "Trending Right Now",
                                items: trendingMovies,
                                ranked: true,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "Trending Right Now", mediaType: "movie")) },
                                onSelect: onSelect
                            )
                            MediaCarouselRow(
                                title: "New Movies",
                                items: newMovies,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "New Movies", mediaType: "movie", sortBy: "release_date.desc")) },
                                onSelect: onSelect
                            )
                            MediaCarouselRow(
                                title: "Popular TV Shows",
                                items: popularTV,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "Popular TV Shows", mediaType: "tv")) },
                                onSelect: onSelect
                            )
                            StudioCarouselRow(studios: BingrCatalog.studios) { studio in
                                onBrowseFilter?(BrowseFilter(title: studio.name, mediaType: "tv", networkId: studio.networkId))
                            }
                            MediaCarouselRow(
                                title: "Blockbuster Action Movies",
                                items: actionItems,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "Blockbuster Action Movies", mediaType: "movie", genreId: 28)) },
                                onSelect: onSelect
                            )
                            TileCarouselRow(title: "Popular Genres", tiles: BingrCatalog.genres) { tile in
                                if let f = tile.filter { onBrowseFilter?(f) }
                            }
                            MediaCarouselRow(
                                title: "Top Rated TV Shows",
                                items: topRatedTV,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "Top Rated TV Shows", mediaType: "tv", sortBy: "vote_average.desc")) },
                                onSelect: onSelect
                            )
                            TileCarouselRow(title: "Popular Languages", tiles: BingrCatalog.languages) { tile in
                                if let f = tile.filter { onBrowseFilter?(f) }
                            }
                            MediaCarouselRow(
                                title: "Anime & Animation",
                                items: animeItems,
                                onViewAll: { onBrowseFilter?(BrowseFilter(title: "Anime & Animation", mediaType: "tv", genreId: 16)) },
                                onSelect: onSelect
                            )
                        } else if filterMode == "movie" {
                            MediaCarouselRow(title: "Trending Movies", items: trendingMovies, ranked: true, onSelect: onSelect)
                            MediaCarouselRow(title: "New Movies", items: newMovies, onSelect: onSelect)
                            MediaCarouselRow(title: "Blockbuster Action Movies", items: actionItems, onSelect: onSelect)
                        } else if filterMode == "tv" {
                            MediaCarouselRow(title: "Popular TV Shows", items: popularTV, ranked: true, onSelect: onSelect)
                            MediaCarouselRow(title: "Top Rated TV Shows", items: topRatedTV, onSelect: onSelect)
                            StudioCarouselRow(studios: BingrCatalog.studios) { studio in
                                onBrowseFilter?(BrowseFilter(title: studio.name, mediaType: "tv", networkId: studio.networkId))
                            }
                        } else if filterMode == "anime" {
                            MediaCarouselRow(title: "Anime & Animation", items: animeItems, ranked: true, onSelect: onSelect)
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
            async let newM = BingrAPI.shared.discover(type: "movie", page: 2)
            async let tv = BingrAPI.shared.discover(type: "tv")
            async let topTV = BingrAPI.shared.discover(type: "tv", sortBy: "vote_average.desc")
            async let anime = BingrAPI.shared.discover(type: "tv", genre: 16)
            async let action = BingrAPI.shared.discover(type: "movie", genre: 28)

            let (m, nm, t, tt, an, ac) = try await (movies, newM, tv, topTV, anime, action)
            trendingMovies = m
            newMovies = nm
            popularTV = t
            topRatedTV = tt
            animeItems = an
            actionItems = ac

            switch filterMode {
            case "movie": heroItems = m
            case "tv": heroItems = t
            case "anime": heroItems = an
            default: heroItems = Array((m.prefix(3) + t.prefix(3)))
            }

            let slides = Array(heroItems.prefix(6))
            Task {
                for item in slides {
                    async let detailReq = BingrAPI.shared.details(type: item.mediaType, id: item.id)
                    async let trailerReq = BingrAPI.shared.directTrailer(type: item.mediaType, id: item.id)

                    if let detail = try? await detailReq, let logo = detail.logo, !logo.isEmpty {
                        await MainActor.run { heroLogos[item.id] = logo }
                    }
                    if let trailerURL = try? await trailerReq {
                        await MainActor.run { heroTrailers[item.id] = trailerURL }
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
