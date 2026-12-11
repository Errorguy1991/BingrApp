import SwiftUI

struct PosterCard: View {
    let item: MediaItem
    var rank: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: URL(string: item.poster ?? "")) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        Rectangle()
                            .fill(Color.white.opacity(0.08))
                            .overlay(
                                Image(systemName: "film")
                                    .font(.title2)
                                    .foregroundColor(.white.opacity(0.3))
                            )
                    default:
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                    }
                }
                .frame(width: 140, height: 210)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                if let rank = rank {
                    Text("#\(rank)")
                        .font(.caption.bold())
                        .foregroundColor(.black)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.white, in: Capsule())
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
            }
            .font(.caption2)
            .foregroundColor(.white.opacity(0.65))
            .lineLimit(1)
        }
        .frame(width: 140)
    }
}

struct MediaCarouselRow: View {
    let title: String
    let items: [MediaItem]
    var ranked: Bool = false
    let onSelect: (MediaItem) -> Void

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundColor(.white)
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
    let items: [MediaItem]
    let onWatch: (MediaItem) -> Void
    let onDetails: (MediaItem) -> Void
    @State private var currentIndex = 0

    var body: some View {
        if !items.isEmpty {
            TabView(selection: $currentIndex) {
                ForEach(Array(items.prefix(6).enumerated()), id: \.element.id) { idx, item in
                    ZStack(alignment: .bottomLeading) {
                        AsyncImage(url: URL(string: item.backdrop ?? item.poster ?? "")) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            default:
                                Rectangle().fill(Color.white.opacity(0.08))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 440)
                        .clipped()

                        LinearGradient(
                            colors: [.clear, .black.opacity(0.55), .black],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Text(item.displayType.uppercased())
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.white.opacity(0.18), in: Capsule())
                                Label(item.displayRating, systemImage: "star.fill")
                                    .font(.caption.bold())
                                    .foregroundColor(.yellow)
                                if let yr = item.year, !yr.isEmpty {
                                    Text(yr)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))
                                }
                            }
                            .foregroundColor(.white)

                            Text(item.title)
                                .font(.largeTitle.bold())
                                .foregroundColor(.white)
                                .lineLimit(2)

                            if let ov = item.overview, !ov.isEmpty {
                                Text(ov)
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.8))
                                    .lineLimit(2)
                                    .frame(maxWidth: 560, alignment: .leading)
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
                                        .font(.subheadline.semibold())
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 11)
                                        .background(Color.white.opacity(0.16), in: Capsule())
                                }
                            }
                            .padding(.top, 4)
                        }
                        .padding(24)
                    }
                    .tag(idx)
                }
            }
            .frame(height: 440)
            .tabViewStyle(.page(indexDisplayMode: .automatic))
        }
    }
}
