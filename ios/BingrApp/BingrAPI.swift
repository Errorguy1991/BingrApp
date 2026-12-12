import Foundation

final class BingrAPI {
    static let shared = BingrAPI()
    private let baseURL = "https://api.bingr.ac/api"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.timeoutIntervalForRequest = 15
        self.session = URLSession(configuration: config)
    }

    func discover(
        type: String,
        genre: Int? = nil,
        language: String? = nil,
        network: Int? = nil,
        sortBy: String = "popularity.desc",
        page: Int = 1
    ) async throws -> [MediaItem] {
        var comps = URLComponents(string: "\(baseURL)/discover/\(type)")!
        var items = [
            URLQueryItem(name: "sort_by", value: sortBy),
            URLQueryItem(name: "page", value: String(page))
        ]
        if let genre = genre {
            items.append(URLQueryItem(name: "genre", value: String(genre)))
        }
        if let language = language, !language.isEmpty {
            items.append(URLQueryItem(name: "with_original_language", value: language))
        }
        if let network = network {
            items.append(URLQueryItem(name: "with_networks", value: String(network)))
        }
        comps.queryItems = items
        let resp: DiscoverResponse = try await fetch(comps.url!)
        return resp.results
    }

    func search(query: String, page: Int = 1) async throws -> [MediaItem] {
        var comps = URLComponents(string: "\(baseURL)/search")!
        comps.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "page", value: String(page))
        ]
        let resp: DiscoverResponse = try await fetch(comps.url!)
        return resp.results
    }

    func details(type: String, id: Int) async throws -> MediaDetail {
        let url = URL(string: "\(baseURL)/details/\(type)/\(id)")!
        return try await fetch(url)
    }

    func similars(type: String, id: Int) async throws -> [MediaItem] {
        let url = URL(string: "\(baseURL)/similars/\(type)/\(id)")!
        let resp: DiscoverResponse = try await fetch(url)
        return resp.results
    }

    func directTrailer(type: String, id: Int) async throws -> URL? {
        let url = URL(string: "\(baseURL)/trailer/\(type)/\(id)")!
        let resp: DirectTrailerResponse = try await fetch(url)
        if let raw = resp.best?.url ?? resp.all?.first?.url, let u = URL(string: raw) {
            return u
        }
        return nil
    }

    private func fetch<T: Decodable>(_ url: URL) async throws -> T {
        var req = URLRequest(url: url)
        req.setValue("https://bingr.ac", forHTTPHeaderField: "Origin")
        req.setValue("https://bingr.ac/", forHTTPHeaderField: "Referer")
        req.setValue("Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw NSError(domain: "BingrAPI", code: code, userInfo: [NSLocalizedDescriptionKey: "Server returned HTTP \(code)"])
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
