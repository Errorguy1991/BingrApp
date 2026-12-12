import SwiftUI

struct CategoriesView: View {
    let onBrowseFilter: (BrowseFilter) -> Void
    let onOpenWeb: (String, URL) -> Void

    private let browseTiles: [CategoryTile] = [
        CategoryTile(title: "Sports", subtitle: nil, colors: [Color(red: 46/255, green: 34/255, blue: 74/255), Color(red: 22/255, green: 18/255, blue: 38/255)], icon: "figure.run", webURL: URL(string: "https://bingr.ac/sports")),
        CategoryTile(title: "Sparks", subtitle: nil, colors: [Color(red: 26/255, green: 52/255, blue: 58/255), Color(red: 14/255, green: 28/255, blue: 34/255)], icon: "bolt.fill", webURL: URL(string: "https://bingr.ac/live-tv")),
        CategoryTile(title: "Anime", subtitle: nil, colors: [Color(red: 58/255, green: 24/255, blue: 86/255), Color(red: 20/255, green: 16/255, blue: 52/255)], icon: "sparkles", filter: BrowseFilter(title: "Anime", mediaType: "tv", genreId: 16))
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Categories")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)
                    Text("Studios, languages, genres and more — pick a lane.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                TileCarouselRow(title: "Browse", tiles: browseTiles) { tile in
                    if let f = tile.filter {
                        onBrowseFilter(f)
                    } else if let url = tile.webURL {
                        onOpenWeb(tile.title, url)
                    }
                }

                StudioCarouselRow(studios: BingrCatalog.studios) { studio in
                    onBrowseFilter(BrowseFilter(title: studio.name, mediaType: "tv", networkId: studio.networkId))
                }

                TileCarouselRow(title: "Popular Languages", tiles: BingrCatalog.languages) { tile in
                    if let f = tile.filter { onBrowseFilter(f) }
                }

                TileCarouselRow(title: "Popular Sports", tiles: BingrCatalog.sports) { tile in
                    if let url = tile.webURL { onOpenWeb(tile.title, url) }
                }

                TileCarouselRow(title: "Popular Genres", tiles: BingrCatalog.genres) { tile in
                    if let f = tile.filter { onBrowseFilter(f) }
                }
            }
            .padding(.bottom, 48)
        }
        .background(Color.black)
    }
}

struct FilteredGridView: View {
    let filter: BrowseFilter
    let onSelect: (MediaItem) -> Void

    @State private var items: [MediaItem] = []
    @State private var isLoading = true
    private let columns = [GridItem(.adaptive(minimum: 146), spacing: 16)]

    var body: some View {
        ScrollView {
            if isLoading {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, minHeight: 300)
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(items) { item in
                        Button {
                            onSelect(item)
                        } label: {
                            PosterCard(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .background(Color.black)
        .navigationTitle(filter.title)
        .navigationBarTitleDisplayMode(.large)
        .task(id: filter.id) {
            isLoading = true
            items = (try? await BingrAPI.shared.discover(
                type: filter.mediaType,
                genre: filter.genreId,
                language: filter.language,
                network: filter.networkId,
                sortBy: filter.sortBy
            )) ?? []
            isLoading = false
        }
    }
}
