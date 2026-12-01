import Foundation

/// Kërkim me YouTube Data API v3 (API zyrtare, e lejuar për App Store).
enum YouTubeAPI {
    struct Page {
        var videos: [Video]
        var nextPageToken: String?
    }

    enum APIError: LocalizedError {
        case missingKey, badResponse(String)
        var errorDescription: String? {
            switch self {
            case .missingKey: return String(localized: "Search needs a YouTube API key. You can still paste links.")
            case .badResponse(let msg): return msg
            }
        }
    }

    static var hasKey: Bool { !Config.youtubeAPIKey.hasPrefix("PASTE_") && !Config.youtubeAPIKey.isEmpty }

    static func search(_ query: String, pageToken: String? = nil) async throws -> Page {
        var items = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "videoEmbeddable", value: "true"),
            URLQueryItem(name: "maxResults", value: "25"),
            URLQueryItem(name: "q", value: query)
        ]
        if let pageToken { items.append(URLQueryItem(name: "pageToken", value: pageToken)) }
        return try await request("search", items)
    }

    static func trending(pageToken: String? = nil) async throws -> Page {
        var items = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "chart", value: "mostPopular"),
            URLQueryItem(name: "maxResults", value: "25"),
            URLQueryItem(name: "regionCode", value: Config.regionCode)
        ]
        if let pageToken { items.append(URLQueryItem(name: "pageToken", value: pageToken)) }
        return try await request("videos", items)
    }

    // MARK: - Private

    private static func request(_ endpoint: String, _ items: [URLQueryItem]) async throws -> Page {
        guard hasKey else { throw APIError.missingKey }
        var comps = URLComponents(string: "https://www.googleapis.com/youtube/v3/\(endpoint)")!
        comps.queryItems = items + [URLQueryItem(name: "key", value: Config.youtubeAPIKey)]
        var req = URLRequest(url: comps.url!)
        // Lejon që çelësi të kufizohet vetëm për këtë app në Google Cloud.
        if let bundle = Bundle.main.bundleIdentifier {
            req.setValue(bundle, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        if let err = decoded.error {
            throw APIError.badResponse(err.message)
        }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw APIError.badResponse(String(localized: "Could not load videos. Try again."))
        }
        let videos: [Video] = (decoded.items ?? []).compactMap { item in
            guard let id = item.videoID, let s = item.snippet else { return nil }
            return Video(id: id,
                         title: s.title.htmlDecoded,
                         channel: s.channelTitle.htmlDecoded,
                         thumbnail: s.thumbnails?.medium?.url ?? s.thumbnails?.high?.url)
        }
        return Page(videos: videos, nextPageToken: decoded.nextPageToken)
    }

    private struct Response: Decodable {
        let items: [Item]?
        let nextPageToken: String?
        let error: APIErrorBody?
    }
    private struct APIErrorBody: Decodable { let message: String }

    private struct Item: Decodable {
        let id: ItemID
        let snippet: Snippet?
        var videoID: String? { id.value }
    }
    /// `search` kthen {"videoId": "..."}; `videos` kthen thjesht "...".
    private struct ItemID: Decodable {
        let value: String?
        init(from decoder: Decoder) throws {
            if let single = try? decoder.singleValueContainer(), let s = try? single.decode(String.self) {
                value = s
            } else {
                let c = try decoder.container(keyedBy: Keys.self)
                value = try c.decodeIfPresent(String.self, forKey: .videoId)
            }
        }
        enum Keys: String, CodingKey { case videoId }
    }
    private struct Snippet: Decodable {
        let title: String
        let channelTitle: String
        let thumbnails: Thumbs?
    }
    private struct Thumbs: Decodable { let medium: Thumb?; let high: Thumb? }
    private struct Thumb: Decodable { let url: URL }
}

private extension String {
    /// API-ja i kthen titujt me &amp; &#39; etj.
    var htmlDecoded: String {
        var s = self
        let map = ["&amp;": "&", "&quot;": "\"", "&#39;": "'", "&apos;": "'", "&lt;": "<", "&gt;": ">"]
        for (k, v) in map { s = s.replacingOccurrences(of: k, with: v) }
        return s
    }
}

extension YouTubeAPI {
    /// Titulli dhe kanali i një videoje nga linku, pa çelës API (oEmbed zyrtar i YouTube).
    static func details(for id: String) async -> Video {
        var comps = URLComponents(string: "https://www.youtube.com/oembed")!
        comps.queryItems = [URLQueryItem(name: "url", value: "https://www.youtube.com/watch?v=\(id)"),
                            URLQueryItem(name: "format", value: "json")]
        struct OEmbed: Decodable { let title: String; let author_name: String }
        if let url = comps.url,
           let (data, _) = try? await URLSession.shared.data(from: url),
           let o = try? JSONDecoder().decode(OEmbed.self, from: data) {
            return Video(id: id, title: o.title, channel: o.author_name)
        }
        return Video(id: id, title: String(localized: "YouTube video"), channel: "")
    }
}
