import SwiftUI

enum NavTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case search = "Search"
    case movies = "Movies"
    case tv = "TV Shows"
    case anime = "Anime"
    case space = "My Space"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .movies: return "film.fill"
        case .tv: return "tv.fill"
        case .anime: return "sparkles.tv.fill"
        case .space: return "bookmark.fill"
        }
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @EnvironmentObject private var watchlist: WatchlistStore
    @EnvironmentObject private var adBlocker: AdBlocker

    @State private var selectedTab: NavTab = .home
    @State private var path: [MediaItem] = []
    @State private var activeWatchTarget: WatchTarget?

    var body: some View {
        Group {
            if sizeClass == .regular {
                // iPadOS Left Sidebar Rail
                HStack(spacing: 0) {
                    sidebarRail
                    Divider().background(Color.white.opacity(0.1))
                    mainNavigation
                }
                .background(Color.black)
            } else {
                // iPhone Bottom TabView
                TabView(selection: $selectedTab) {
                    ForEach(NavTab.allCases) { tab in
                        NavigationStack(path: $path) {
                            tabContent(for: tab)
                                .navigationDestination(for: MediaItem.self) { item in
                                    detailScreen(for: item)
                                }
                        }
                        .tabItem {
                            Label(tab.rawValue, systemImage: tab.icon)
                        }
                        .tag(tab)
                    }
                }
                .tint(.white)
            }
        }
        .fullScreenCover(item: $activeWatchTarget) { target in
            PlayerWebSheet(target: target)
        }
    }

    private var sidebarRail: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "play.square.stack.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                Text("Bingr")
                    .font(.title3.bold())
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 18)
            .padding(.top, 20)
            .padding(.bottom, 16)

            ForEach(NavTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    selectedTab = tab
                    path.removeAll()
                } label: {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(isSelected ? Color.white : Color.clear)
                            .frame(width: 3, height: 22)
                        Image(systemName: tab.icon)
                            .frame(width: 22)
                        Text(tab.rawValue)
                            .font(.subheadline.weight(isSelected ? .bold : .medium))
                        Spacer()
                    }
                    .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                    .padding(.vertical, 10)
                    .padding(.trailing, 14)
                    .background(isSelected ? Color.white.opacity(0.1) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Label("Ad-Free Active", systemImage: "shield.checkmark.fill")
                    .font(.caption.bold())
                    .foregroundColor(.green)
                Text("uBlockDNS: \(adBlocker.ublockProfileKey)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
            }
            .padding(16)
        }
        .frame(width: 210)
        .background(Color.black)
    }

    private var mainNavigation: some View {
        NavigationStack(path: $path) {
            tabContent(for: selectedTab)
                .navigationDestination(for: MediaItem.self) { item in
                    detailScreen(for: item)
                }
        }
        .tint(.white)
    }

    @ViewBuilder
    private func tabContent(for tab: NavTab) -> some View {
        switch tab {
        case .home:
            HomeView(filterMode: "all", onSelect: openDetail, onWatch: quickWatch)
        case .movies:
            HomeView(filterMode: "movie", onSelect: openDetail, onWatch: quickWatch)
        case .tv:
            HomeView(filterMode: "tv", onSelect: openDetail, onWatch: quickWatch)
        case .anime:
            HomeView(filterMode: "anime", onSelect: openDetail, onWatch: quickWatch)
        case .search:
            ExploreView(onSelect: openDetail)
        case .space:
            mySpaceView
        }
    }

    private var mySpaceView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("My Space")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                // uBlockDNS & Ad-Free Card
                VStack(alignment: .leading, spacing: 10) {
                    Label("Ad-Free & uBlockDNS", systemImage: "shield.checkmark.fill")
                        .font(.headline)
                        .foregroundColor(.green)
                    Text(adBlocker.dnsStatusText)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.75))
                    HStack {
                        TextField("uBlockDNS Profile Key", text: $adBlocker.ublockProfileKey)
                            .textFieldStyle(.roundedBorder)
                        Button("Apply System DNS") {
                            adBlocker.applySystemDNS()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundColor(.black)
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 20)

                if watchlist.items.isEmpty {
                    Text("Your watchlist is empty. Tap + Watchlist on any movie or series.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                        .padding(.horizontal, 20)
                } else {
                    Text("Watchlist")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 16)], spacing: 20) {
                        ForEach(watchlist.items) { item in
                            Button {
                                openDetail(item)
                            } label: {
                                PosterCard(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 40)
        }
        .background(Color.black)
    }

    private func detailScreen(for item: MediaItem) -> some View {
        DetailView(
            item: item,
            onWatch: { target in
                activeWatchTarget = target
            },
            onSelectSimilar: { sim in
                path.append(sim)
            }
        )
    }

    private func openDetail(_ item: MediaItem) {
        path.append(item)
    }

    private func quickWatch(_ item: MediaItem) {
        activeWatchTarget = WatchTarget(
            tmdbId: item.id,
            mediaType: item.mediaType,
            title: item.title,
            season: item.mediaType == "tv" ? 1 : nil,
            episode: item.mediaType == "tv" ? 1 : nil
        )
    }
}
