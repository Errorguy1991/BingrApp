import SwiftUI
import UIKit

final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 300
        cache.totalCostLimit = 120 * 1024 * 1024
    }

    func get(_ key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func set(_ image: UIImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
}

final class RemoteImageSession {
    static let shared = RemoteImageSession()
    let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.httpMaximumConnectionsPerHost = 12
        cfg.waitsForConnectivity = true
        cfg.timeoutIntervalForRequest = 20
        cfg.requestCachePolicy = .returnCacheDataElseLoad
        cfg.urlCache = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 200 * 1024 * 1024,
            diskPath: "bingr_img_cache"
        )
        self.session = URLSession(configuration: cfg)
    }
}

struct RemoteImage<Placeholder: View>: View {
    let urlString: String?
    var contentMode: ContentMode = .fill
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var loadedURL: String?

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                placeholder()
            }
        }
        .task(id: urlString) {
            await loadIfNeeded()
        }
    }

    private func loadIfNeeded() async {
        guard let raw = urlString, !raw.isEmpty, let url = URL(string: raw) else { return }
        if loadedURL == raw, image != nil { return }

        if let cached = ImageCache.shared.get(raw) {
            self.image = cached
            self.loadedURL = raw
            return
        }

        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        req.setValue("https://bingr.ac/", forHTTPHeaderField: "Referer")
        req.setValue("image/webp,image/png,image/jpeg,image/*;q=0.8", forHTTPHeaderField: "Accept")

        do {
            let (data, resp) = try await RemoteImageSession.shared.session.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let uiImg = UIImage(data: data) else { return }
            ImageCache.shared.set(uiImg, for: raw)
            await MainActor.run {
                self.image = uiImg
                self.loadedURL = raw
            }
        } catch {
            // Silent fallback to placeholder
        }
    }
}
