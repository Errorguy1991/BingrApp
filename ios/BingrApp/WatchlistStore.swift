import Foundation

@MainActor
final class WatchlistStore: ObservableObject {
    @Published var items: [MediaItem] = []

    private let key = "bingr_watchlist_v1"

    init() {
        load()
    }

    func contains(_ item: MediaItem) -> Bool {
        items.contains(where: { $0.id == item.id && $0.mediaType == item.mediaType })
    }

    func toggle(_ item: MediaItem) {
        if contains(item) {
            items.removeAll(where: { $0.id == item.id && $0.mediaType == item.mediaType })
        } else {
            items.insert(item, at: 0)
        }
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([MediaItem].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
