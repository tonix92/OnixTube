import Foundation

enum Config {
    static let privacyPolicyURL = URL(string: "https://tonix92.github.io/OnixTube/privacy.html")!
    static let supportURL = URL(string: "https://tonix92.github.io/OnixTube/")!

    /// Shtohet te user agent, që faqet (p.sh. hyrja me Google) ta trajtojnë si Safari.
    static let safariUserAgentSuffix = "Version/18.0 Mobile/15E148 Safari/604.1"
}
