import Foundation
import SwiftUI

struct DiscoverResponse: Codable {
    let page: Int?
    let totalPages: Int?
    let results: [MediaItem]

    enum CodingKeys: String, CodingKey {
        case page
        case totalPages = "total_pages"
        case results
    }
}

struct MediaItem: Codable, Identifiable, Hashable {
    let id: Int
    let type: String?
    let title: String
    let year: String?
    let poster: String?
    let backdrop: String?
    let backdropOriginal: String?
    let rating: Double?
    let overview: String?
    let adult: Bool?
    let logoBackdrop: String?

    enum CodingKeys: String, CodingKey {
        case id, type, title, year, poster, backdrop, rating, overview, adult
        case backdropOriginal = "backdrop_original"
        case logoBackdrop = "logo_backdrop"
    }

    var mediaType: String {
        (type ?? "movie").lowercased() == "tv" ? "tv" : "movie"
    }

    var displayRating: String {
        guard let r = rating, r > 0 else { return "NR" }
        return String(format: "%.1f", r)
    }

    var displayType: String {
        mediaType == "tv" ? "Series" : "Movie"
    }
}

struct TrailerInfo: Codable {
    let provider: String?
    let key: String?
    let url: String?
    let embed: String?
}

struct DirectTrailerStream: Codable {
    let url: String?
    let mime: String?
    let quality: String?
}

struct DirectTrailerResponse: Codable {
    let provider: String?
    let best: DirectTrailerStream?
    let all: [DirectTrailerStream]?
}

struct MediaDetail: Codable {
    let id: Int
    let type: String?
    let title: String
    let year: String?
    let poster: String?
    let backdrop: String?
    let backdropOriginal: String?
    let logo: String?
    let rating: Double?
    let overview: String?
    let certification: String?
    let runtime: String?
    let status: String?
    let imdbId: String?
    let genres: [String]?
    let seasons: [SeasonInfo]?
    let similars: [MediaItem]?
    let trailer: TrailerInfo?

    enum CodingKeys: String, CodingKey {
        case id, type, title, year, poster, backdrop, logo, rating, overview
        case certification, runtime, status, genres, seasons, similars, trailer
        case backdropOriginal = "backdrop_original"
        case imdbId = "imdb_id"
    }
}

struct SeasonInfo: Codable, Identifiable, Hashable {
    let season: Int
    let name: String
    let episodes: Int
    let poster: String?
    let airDate: String?

    var id: Int { season }

    enum CodingKeys: String, CodingKey {
        case season, name, episodes, poster
        case airDate = "air_date"
    }
}

struct WatchTarget: Identifiable, Hashable {
    let id = UUID()
    let tmdbId: Int
    let mediaType: String
    let title: String
    let season: Int?
    let episode: Int?

    var watchURL: URL {
        if mediaType == "tv" {
            let s = season ?? 1
            let e = episode ?? 1
            return URL(string: "https://bingr.ac/watch/tv/\(tmdbId)/\(s)/\(e)")!
        } else {
            return URL(string: "https://bingr.ac/watch/movie/\(tmdbId)")!
        }
    }

    var subtitle: String {
        if mediaType == "tv", let s = season, let e = episode {
            return "S\(s) · E\(e)"
        }
        return "Movie"
    }
}

struct BrowseFilter: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let mediaType: String
    var genreId: Int? = nil
    var language: String? = nil
    var networkId: Int? = nil
    var sortBy: String = "popularity.desc"
}

struct StudioItem: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String?
    let accentColor: Color
    let networkId: Int
}

struct CategoryTile: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String?
    let colors: [Color]
    let icon: String?
    var filter: BrowseFilter? = nil
    var webURL: URL? = nil
}
