import SwiftUI

/// Crisp 4-point starburst with diagonal swoosh inspired by Bingr's brand mark
struct BingrLogoMark: View {
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            // Diagonal motion trails
            Path { p in
                p.move(to: CGPoint(x: size * 0.14, y: size * 0.78))
                p.addLine(to: CGPoint(x: size * 0.44, y: size * 0.48))
                p.move(to: CGPoint(x: size * 0.24, y: size * 0.88))
                p.addLine(to: CGPoint(x: size * 0.50, y: size * 0.62))
            }
            .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: size * 0.08, lineCap: .round))

            // Tilted 4-point starburst
            StarburstShape()
                .fill(Color.white)
                .frame(width: size * 0.72, height: size * 0.72)
                .offset(x: size * 0.08, y: -size * 0.06)
        }
        .frame(width: size, height: size)
    }
}

private struct StarburstShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let outer = min(rect.width, rect.height) * 0.5
        let inner = outer * 0.26
        var path = Path()
        for i in 0..<8 {
            let angle = (Double(i) * 45.0 - 20.0) * .pi / 180.0
            let r = (i % 2 == 0) ? outer : inner
            let pt = CGPoint(x: cx + CGFloat(cos(angle)) * r, y: cy + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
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
                .padding(.horizontal, 24)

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
                    .padding(.horizontal, 24)
                }
            }
        }
    }
}

struct HeroBannerView: View {
    let items: [MediaItem]
    let heroLogos: [Int: String]
    let onWatch: (MediaItem) -> Void
    let onDetails: (MediaItem) -> Void
    @State private var currentIndex = 0

    var body: some View {
        if !items.isEmpty {
            TabView(selection: $currentIndex) {
                ForEach(Array(items.prefix(6).enumerated()), id: \.element.id) { idx, item in
                    heroSlide(item)
                        .tag(idx)
                }
            }
            .frame(height: 500)
            .tabViewStyle(.page(indexDisplayMode: .automatic))
        }
    }

    private func heroSlide(_ item: MediaItem) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(urlString: item.backdropOriginal ?? item.backdrop ?? item.poster) {
                Rectangle().fill(Color.white.opacity(0.05))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 500)
            .clipped()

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

            VStack(alignment: .leading, spacing: 14) {
                if let logoUrl = heroLogos[item.id], !logoUrl.lowercased().hasSuffix(".svg") {
                    RemoteImage(urlString: logoUrl, contentMode: .fit) {
                        heroTitleText(item.title)
                    }
                    .frame(maxWidth: 340, maxHeight: 110, alignment: .leading)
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
                            .padding(.horizontal, 22)
                            .padding(.vertical, 12)
                            .background(Color.white, in: Capsule())
                    }

                    Button {
                        onDetails(item)
                    } label: {
                        Label("See More", systemImage: "info.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.45), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 36)
        }
    }

    private func heroTitleText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 36, weight: .bold, design: .default))
            .foregroundColor(.white)
            .lineLimit(2)
            .shadow(color: .black.opacity(0.6), radius: 8)
    }
}
