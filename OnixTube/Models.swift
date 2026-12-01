import Foundation

/// Një faqe/video e ruajtur (të preferuarat, shiko më vonë, historiku).
struct SavedPage: Codable, Identifiable, Hashable {
    var url: URL
    var title: String
    var date = Date()

    var id: String { url.absoluteString }

    /// Fotoja e videos për linket e YouTube.
    var thumbnail: URL? {
        guard let vid = VideoLink.videoID(from: url.absoluteString) else { return nil }
        return URL(string: "https://i.ytimg.com/vi/\(vid)/mqdefault.jpg")
    }

    var host: String {
        var h = url.host ?? ""
        for prefix in ["www.", "m."] where h.hasPrefix(prefix) { h.removeFirst(prefix.count) }
        return h
    }
}

enum VideoLink {
    /// Nxjerr ID-në e videos nga një link YouTube.
    static func videoID(from text: String) -> String? {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let idPattern = "^[A-Za-z0-9_-]{11}$"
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

    /// Kthen tekstin e shkruar në një URL: adresë e drejtpërdrejtë ose kërkim në YouTube.
    static func url(forInput input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let looksLikeURL = !text.contains(" ") && text.contains(".")
        if looksLikeURL {
            let withScheme = text.lowercased().hasPrefix("http://") || text.lowercased().hasPrefix("https://")
                ? text : "https://" + text
            if let u = URL(string: withScheme), u.host != nil { return u }
        }
        var comps = URLComponents(string: "https://m.youtube.com/results")!
        comps.queryItems = [URLQueryItem(name: "search_query", value: text)]
        return comps.url
    }
}
