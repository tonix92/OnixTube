import Foundation

/// Ndrysho këto vlera para se ta publikosh.
enum Config {
    /// Çelësi i YouTube Data API v3 (Google Cloud Console). Pa të, kërkimi nuk punon,
    /// por linket e ngjitura dhe Biblioteka punojnë njësoj.
    static let youtubeAPIKey = "PASTE_YOUR_YOUTUBE_API_KEY"

    /// Adresa e faqes tënde (duhet edhe për Privacy Policy në App Store).
    /// Përdoret si "origin" për player-in zyrtar të YouTube.
    static let website = "https://onixtube.app"

    static let privacyPolicyURL = URL(string: "https://tonix92.github.io/OnixTube/privacy.html")!
    static let youtubeTermsURL = URL(string: "https://www.youtube.com/t/terms")!
    static let googlePrivacyURL = URL(string: "https://policies.google.com/privacy")!

    /// Rajoni për videot "Në trend" kur nuk ke kërkuar ende asgjë.
    static var regionCode: String {
        Locale.current.region?.identifier ?? "US"
    }
}
