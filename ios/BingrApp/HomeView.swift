import SwiftUI

struct HomeView: View {
    let filterMode: String // "all", "movie", "tv", "anime"
    let onSelect: (MediaItem) -> Void
    let onWatch: (MediaItem) -> Void

    @State private var heroItems: [MediaItem] = []
    @State private var trendingMovies: [MediaItem] = []
    @State private var popularTV: [MediaItem] = []
    @State private var animeItems: [MediaItem] = []
    @State private var actionItems: [MediaItem] = []
    @State private var scifiItems: [MediaItem] = []
    @State private var comedyItems: [MediaItem] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 26) {
                if isLoading && heroItems.isEmpty {
                    ProgressView("Loading Bingr...")
                        .tint(.white)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 340)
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
                    .frame(maxWidth: .infinity, minHeight: 340)
                } else {
                    HeroBannerView(items: heroItems, onWatch: onWatch, onDetails: onSelect)

                    if filterMode == "all" || filterMode == "movie" {
                        MediaCarouselRow(title: "Trending Movies", items: trendingMovies, ranked: true, onSelect: onSelect)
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
            .padding(.bottom, 40)
        }
        .background(Color.black)
        .refreshable {
            await loadData()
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
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
