import SwiftUI

enum NavTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case search = "Search"
    case tv = "TV Shows"
    case anime = "Anime"
    case movies = "Movies"
    case space = "My Space"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "house"
        case .search: return "magnifyingglass"
        case .tv: return "tv"
        case .anime: return "sparkles"
        case .movies: return "film"
        case .space: return "person.circle"
        }
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var watchlist: WatchlistStore
    @EnvironmentObject private var adBlocker: AdBlocker

    @State private var selectedTab: NavTab = .home
    @State private var path: [MediaItem] = []
    @State private var activeWatchTarget: WatchTarget?

    var body: some View {
        Group {
            if sizeClass == .regular {
                // iPadOS: Floating transparent gradient icon rail over full-bleed content (matching bingr.ac)
                ZStack(alignment: .leading) {
                    mainNavigation
                        .padding(.leading, 72)

                    sidebarRail
                }
                .background(Color.black)
            } else {
                // iPhone: Clean dark bottom TabView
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
        VStack(spacing: 22) {
            Button {
                selectedTab = .home
                path.removeAll()
            } label: {
                BingrLogoMark(size: 36)
            }
            .buttonStyle(.plain)
            .padding(.top, 22)
            .padding(.bottom, 10)

            ForEach(NavTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    selectedTab = tab
                    path.removeAll()
                } label: {
                    ZStack(alignment: .leading) {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white)
                                .frame(width: 3, height: 24)
                        }

                        Image(systemName: tab.icon)
                            .font(.system(size: isSelected ? 22 : 20, weight: isSelected ? .semibold : .light))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.55))
                            .frame(maxWidth: .infinity)
                    }
                    .frame(height: 36)
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .frame(width: 72)
        .frame(maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [.black.opacity(0.92), .black.opacity(0.65), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .ignoresSafeArea()
        )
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
            HomeView(filterMode: "all", onSelect: openDetail, onWatch: quickWatch, onOpenSearch: { selectedTab = .search })
        case .movies:
            HomeView(filterMode: "movie", onSelect: openDetail, onWatch: quickWatch, onOpenSearch: { selectedTab = .search })
        case .tv:
            HomeView(filterMode: "tv", onSelect: openDetail, onWatch: quickWatch, onOpenSearch: { selectedTab = .search })
        case .anime:
            HomeView(filterMode: "anime", onSelect: openDetail, onWatch: quickWatch, onOpenSearch: { selectedTab = .search })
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
                    .padding(.horizontal, 24)
                    .padding(.top, 24)

                // Ad-Free & uBlockDNS Card (no paid entitlement needed)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label(adBlocker.statusMessage, systemImage: "shield.checkmark.fill")
                            .font(.headline)
                            .foregroundColor(.green)
                        Spacer()
                    }
                    Text("Profile Key: \(adBlocker.ublockProfileKey)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))

                    HStack(spacing: 12) {
                        TextField("uBlockDNS Profile Key", text: $adBlocker.ublockProfileKey)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 320)

                        Button("Copy Key") {
                            adBlocker.copyProfileKey()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundColor(.black)

                        Button("Install DNS Profile") {
                            adBlocker.copyProfileKey()
                            if let url = URL(string: "https://ublockdns.com/") {
                                openURL(url)
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }
                }
                .padding(18)
                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 24)

                if watchlist.items.isEmpty {
                    Text("Your watchlist is empty. Tap + Watchlist on any movie or series.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                        .padding(.horizontal, 24)
                } else {
                    Text("Watchlist")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 146), spacing: 16)], spacing: 20) {
                        ForEach(watchlist.items) { item in
                            Button {
                                openDetail(item)
                            } label: {
                                PosterCard(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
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
