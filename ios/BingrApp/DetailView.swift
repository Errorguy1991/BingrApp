import SwiftUI

struct DetailView: View {
    let item: MediaItem
    let onWatch: (WatchTarget) -> Void
    let onSelectSimilar: (MediaItem) -> Void

    @EnvironmentObject private var watchlist: WatchlistStore
    @State private var detail: MediaDetail?
    @State private var selectedSeason: Int = 1
    @State private var isLoading = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                // Hero Backdrop
                ZStack(alignment: .bottomLeading) {
                    RemoteImage(urlString: detail?.backdropOriginal ?? detail?.backdrop ?? item.backdrop ?? item.poster) {
                        Rectangle().fill(Color.white.opacity(0.06))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 400)
                    .clipped()

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.55), .black],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        if let logo = detail?.logo, !logo.isEmpty, !logo.lowercased().hasSuffix(".svg") {
                            RemoteImage(urlString: logo, contentMode: .fit) {
                                Text(detail?.title ?? item.title)
                                    .font(.largeTitle.bold())
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: 340, maxHeight: 100, alignment: .leading)
                        } else {
                            Text(detail?.title ?? item.title)
                                .font(.largeTitle.bold())
                                .foregroundColor(.white)
                        }

                        HStack(spacing: 10) {
                            Label(item.displayRating, systemImage: "star.fill")
                                .foregroundColor(.yellow)
                            if let yr = detail?.year ?? item.year, !yr.isEmpty {
                                Text(yr)
                            }
                            if let rt = detail?.runtime, !rt.isEmpty {
                                Text("· \(rt)")
                            }
                            if let cert = detail?.certification, !cert.isEmpty {
                                Text(cert)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                            }
                        }
                        .font(.caption.bold())
                        .foregroundColor(.white.opacity(0.85))

                        if let genres = detail?.genres, !genres.isEmpty {
                            Text(genres.joined(separator: " · "))
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }

                        HStack(spacing: 12) {
                            Button {
                                onWatch(WatchTarget(
                                    tmdbId: item.id,
                                    mediaType: item.mediaType,
                                    title: detail?.title ?? item.title,
                                    season: item.mediaType == "tv" ? selectedSeason : nil,
                                    episode: item.mediaType == "tv" ? 1 : nil
                                ))
                            } label: {
                                Label(item.mediaType == "tv" ? "Watch S\(selectedSeason) E1" : "Watch Now", systemImage: "play.fill")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 22)
                                    .padding(.vertical, 12)
                                    .background(Color.white, in: Capsule())
                            }

                            Button {
                                watchlist.toggle(item)
                            } label: {
                                Label(
                                    watchlist.contains(item) ? "In My Space" : "Watchlist",
                                    systemImage: watchlist.contains(item) ? "checkmark" : "plus"
                                )
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(Color.black.opacity(0.45), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(24)
                }

                // Overview
                if let ov = detail?.overview ?? item.overview, !ov.isEmpty {
                    Text(ov)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 24)
                }

                // Seasons & Episodes (for TV Series)
                if item.mediaType == "tv", let seasons = detail?.seasons, !seasons.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Episodes")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                            Spacer()
                            Picker("Season", selection: $selectedSeason) {
                                ForEach(seasons) { s in
                                    Text("\(s.name) (\(s.episodes) ep)").tag(s.season)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(.white)
                        }
                        .padding(.horizontal, 24)

                        if let currentSeason = seasons.first(where: { $0.season == selectedSeason }) ?? seasons.first {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12)], spacing: 12) {
                                ForEach(1...max(1, currentSeason.episodes), id: \.self) { ep in
                                    Button {
                                        onWatch(WatchTarget(
                                            tmdbId: item.id,
                                            mediaType: "tv",
                                            title: detail?.title ?? item.title,
                                            season: currentSeason.season,
                                            episode: ep
                                        ))
                                    } label: {
                                        HStack {
                                            Image(systemName: "play.circle.fill")
                                                .font(.title3)
                                                .foregroundColor(.white)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("Episode \(ep)")
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundColor(.white)
                                                Text("S\(currentSeason.season) · E\(ep)")
                                                    .font(.caption2)
                                                    .foregroundColor(.white.opacity(0.6))
                                            }
                                            Spacer()
                                        }
                                        .padding(12)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                }

                // Similar Titles
                if let similars = detail?.similars, !similars.isEmpty {
                    MediaCarouselRow(title: "More Like This", items: similars, onSelect: onSelectSimilar)
                }
            }
            .padding(.bottom, 40)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background(Color.black)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: item.id) {
            isLoading = true
            detail = try? await BingrAPI.shared.details(type: item.mediaType, id: item.id)
            if let firstSeason = detail?.seasons?.first?.season {
                selectedSeason = firstSeason
            }
            isLoading = false
        }
    }
}
