import SwiftUI

enum NavTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case search = "Search"
    case tv = "TV"
    case anime = "Anime"
    case movies = "Movies"
    case sports = "Sports"
    case sparks = "Sparks"
    case categories = "Categories"
    case space = "My Space"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "house"
        case .search: return "magnifyingglass"
        case .tv: return "tv"
        case .anime: return "sparkles"
        case .movies: return "popcorn"
        case .sports: return "sportscourt"
        case .sparks: return "bolt"
        case .categories: return "square.grid.2x2"
        case .space: return "person.circle"
        }
    }
}

enum RouteDestination: Hashable {
    case detail(MediaItem)
    case filtered(BrowseFilter)
}

struct WebPageTarget: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var watchlist: WatchlistStore
    @EnvironmentObject private var adBlocker: AdBlocker

    @State private var selectedTab: NavTab = .home
    @State private var path: [RouteDestination] = []
    @State private var activeWatchTarget: WatchTarget?
    @State private var activeWebPage: WebPageTarget?

    private let iPhoneTabs: [NavTab] = [.home, .search, .movies, .categories, .space]

    var body: some View {
        Group {
            if sizeClass == .regular {
                // iPadOS: All 9 icons in floating transparent gradient rail (exact match to bingr.ac)
                ZStack(alignment: .leading) {
                    mainNavigation
                        .padding(.leading, 72)

                    sidebarRail
                }
                .background(Color.black)
            } else {
                // iPhone: Clean dark bottom TabView
                TabView(selection: $selectedTab) {
                    ForEach(iPhoneTabs) { tab in
                        NavigationStack(path: $path) {
                            tabContent(for: tab)
                                .navigationDestination(for: RouteDestination.self) { dest in
                                    destinationView(dest)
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
        .fullScreenCover(item: $activeWebPage) { page in
            AdFreeWebPageSheet(title: page.title, url: page.url)
        }
    }

    private var sidebarRail: some View {
        VStack(spacing: 16) {
            Button {
                selectedTab = .home
                path.removeAll()
            } label: {
                BingrLogoMark(size: 36)
            }
            .buttonStyle(.plain)
            .padding(.top, 20)
            .padding(.bottom, 8)

            ForEach(NavTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    if tab == .sports {
                        activeWebPage = WebPageTarget(title: "Sports", url: URL(string: "https://bingr.ac/sports")!)
                    } else if tab == .sparks {
                        activeWebPage = WebPageTarget(title: "Sparks", url: URL(string: "https://bingr.ac/live-tv")!)
                    } else {
                        selectedTab = tab
                        path.removeAll()
                    }
                } label: {
                    ZStack(alignment: .leading) {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white)
                                .frame(width: 3, height: 22)
                        }

                        Image(systemName: tab.icon)
                            .font(.system(size: isSelected ? 20 : 18, weight: isSelected ? .semibold : .light))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.55))
                            .frame(maxWidth: .infinity)
                    }
                    .frame(height: 32)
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
                .navigationDestination(for: RouteDestination.self) { dest in
                    destinationView(dest)
                }
        }
        .tint(.white)
    }

    @ViewBuilder
    private func destinationView(_ dest: RouteDestination) -> some View {
        switch dest {
        case .detail(let item):
            detailScreen(for: item)
        case .filtered(let filter):
            FilteredGridView(filter: filter, onSelect: openDetail)
        }
    }

    @ViewBuilder
    private func tabContent(for tab: NavTab) -> some View {
        switch tab {
        case .home:
            HomeView(
                filterMode: "all",
                onSelect: openDetail,
                onWatch: quickWatch,
                onOpenSearch: { selectedTab = .search },
                onBrowseFilter: openFilter,
                onOpenWeb: openWeb
            )
        case .movies:
            HomeView(
                filterMode: "movie",
                onSelect: openDetail,
                onWatch: quickWatch,
                onOpenSearch: { selectedTab = .search },
                onBrowseFilter: openFilter,
                onOpenWeb: openWeb
            )
        case .tv:
            HomeView(
                filterMode: "tv",
                onSelect: openDetail,
                onWatch: quickWatch,
                onOpenSearch: { selectedTab = .search },
                onBrowseFilter: openFilter,
                onOpenWeb: openWeb
            )
        case .anime:
            HomeView(
                filterMode: "anime",
                onSelect: openDetail,
                onWatch: quickWatch,
                onOpenSearch: { selectedTab = .search },
                onBrowseFilter: openFilter,
                onOpenWeb: openWeb
            )
        case .search:
            ExploreView(onSelect: openDetail)
        case .categories:
            CategoriesView(onBrowseFilter: openFilter, onOpenWeb: openWeb)
        case .space:
            mySpaceView
        case .sports, .sparks:
            HomeView(filterMode: "all", onSelect: openDetail, onWatch: quickWatch)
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

                VStack(alignment: .leading, spacing: 12) {
                    Label(adBlocker.statusMessage, systemImage: "shield.checkmark.fill")
                        .font(.headline)
                        .foregroundColor(.green)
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
                path.append(.detail(sim))
            }
        )
    }

    private func openDetail(_ item: MediaItem) {
        path.append(.detail(item))
    }

    private func openFilter(_ filter: BrowseFilter) {
        path.append(.filtered(filter))
    }

    private func openWeb(_ title: String, _ url: URL) {
        activeWebPage = WebPageTarget(title: title, url: url)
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

struct AdFreeWebPageSheet: View {
    let title: String
    let url: URL
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var adBlocker: AdBlocker
    @State private var isLoading = true

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            AdFreePlayerWebView(
                url: url,
                contentRuleList: adBlocker.contentRuleList,
                antiAdScript: adBlocker.makeAntiAdUserScript(),
                isLoading: $isLoading
            )
            .ignoresSafeArea(edges: .bottom)

            HStack {
                Button { dismiss() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.down")
                        Text("Back")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                }
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Spacer()
                if isLoading { ProgressView().tint(.white) }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }
}
