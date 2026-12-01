import Foundation

struct Video: Codable, Identifiable, Hashable {
    let id: String          // YouTube video ID (11 karaktere)
    var title: String
    var channel: String
    var thumbnail: URL?

    init(id: String, title: String, channel: String, thumbnail: URL? = nil) {
        self.id = id
        self.title = title
        self.channel = channel
        self.thumbnail = thumbnail ?? URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg")
    }

    var watchURL: URL { URL(string: "https://www.youtube.com/watch?v=\(id)")! }
}

struct Playlist: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var videos: [Video] = []
}

enum VideoLink {
    /// Nxjerr ID-në e videos nga çdo lloj linku YouTube (ose nga vetë ID-ja).
    static func videoID(from text: String) -> String? {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let idPattern = "^[A-Za-z0-9_-]{11}$"
        if s.range(of: idPattern, options: .regularExpression) != nil { return s }

        guard let url = URL(string: s), let host = url.host?.lowercased() else { return nil }
        let isYouTube = host.hasSuffix("youtube.com") || host.hasSuffix("youtube-nocookie.com")
        let parts = url.pathComponents.filter { $0 != "/" }

        var candidate: String?
        if host.hasSuffix("youtu.be") {
            candidate = parts.first
        } else if isYouTube {
            if let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "v" })?.value {
                candidate = v
            } else if parts.count >= 2, ["shorts", "embed", "live", "v"].contains(parts[0]) {
                candidate = parts[1]
            }
        }
        guard let id = candidate, id.range(of: idPattern, options: .regularExpression) != nil else { return nil }
        return id
    }
}
