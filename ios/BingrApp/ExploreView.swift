import SwiftUI

struct ExploreView: View {
    let onSelect: (MediaItem) -> Void

    @State private var query = ""
    @State private var results: [MediaItem] = []
    @State private var selectedGenreId: Int? = nil
    @State private var isLoading = false

    private let genres: [(id: Int, name: String)] = [
        (28, "Action"),
        (35, "Comedy"),
        (18, "Drama"),
        (27, "Horror"),
        (878, "Sci-Fi"),
        (53, "Thriller"),
        (80, "Crime"),
        (16, "Animation"),
        (10749, "Romance")
    ]

    private let columns = [GridItem(.adaptive(minimum: 140), spacing: 16)]

    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.white.opacity(0.6))
                TextField("Search movies, series, anime...", text: $query)
                    .foregroundColor(.white)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit {
                        Task { await runSearch() }
                    }
                if !query.isEmpty {
                    Button {
                        query = ""
                        Task { await loadGenreOrTrending() }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 20)
            .padding(.top, 12)

            // Genre Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    genreChip(id: nil, name: "All")
                    ForEach(genres, id: \.id) { g in
                        genreChip(id: g.id, name: g.name)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }

            if isLoading {
                Spacer()
                ProgressView()
                    .tint(.white)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(results) { item in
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
        }
        .background(Color.black)
        .task {
            await loadGenreOrTrending()
        }
        .onChange(of: query) { newValue in
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count >= 2 {
                Task {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    if query.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed {
                        await runSearch()
                    }
                }
            } else if trimmed.isEmpty {
                Task { await loadGenreOrTrending() }
            }
        }
    }

    private func genreChip(id: Int?, name: String) -> some View {
        let active = selectedGenreId == id && query.isEmpty
        return Button {
            query = ""
            selectedGenreId = id
            Task { await loadGenreOrTrending() }
        } label: {
            Text(name)
                .font(.caption.bold())
                .foregroundColor(active ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(active ? Color.white : Color.white.opacity(0.12), in: Capsule())
        }
    }

    private func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        isLoading = true
        results = (try? await BingrAPI.shared.search(query: q)) ?? []
        isLoading = false
    }

    private func loadGenreOrTrending() async {
        isLoading = true
        results = (try? await BingrAPI.shared.discover(type: "movie", genre: selectedGenreId)) ?? []
        isLoading = false
    }
}
