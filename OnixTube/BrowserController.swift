import SwiftUI
import UIKit
import WebKit

/// Shfletuesi i brendshëm (WKWebView) për faqet e videove, me Picture-in-Picture.
/// Një instancë e vetme për gjithë app-in, që PiP të vazhdojë edhe kur mbyllet ekrani i shfletuesit.
@MainActor
final class BrowserController: NSObject, ObservableObject {
    let webView: WKWebView
    weak var library: Library?

    @Published var isPresented = false
    @Published var message: String?
    @Published private(set) var title = ""
    @Published private(set) var url: URL?
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false
    @Published private(set) var progress: Double = 0

    private var observations: [NSKeyValueObservation] = []

    var currentPage: SavedPage? {
        guard let url else { return nil }
        return SavedPage(url: url, title: title.isEmpty ? (url.host ?? url.absoluteString) : title)
    }

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.applicationNameForUserAgent = Config.safariUserAgentSuffix
        config.websiteDataStore = .default()   // mban hyrjen në llogari (cookies)
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        installScripts()

        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        if #available(iOS 16.4, *) { webView.isInspectable = true }

        observations = [
            webView.observe(\.title, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.titleChanged(wv.title ?? "") }
            },
            webView.observe(\.url, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.url = wv.url }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.canGoBack = wv.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.canGoForward = wv.canGoForward }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.isLoading = wv.isLoading }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                Task { @MainActor in self?.progress = wv.estimatedProgress }
            }
        ]
    }

    // MARK: - Skriptet (bllokuesi i reklamave, SponsorBlock, PiP)

    static let settingDefaults: [String: Any] = [
        "adblock": true, "sponsorblock": true, "hideShorts": false, "backgroundPlay": true,
        "sb_sponsor": true, "sb_selfpromo": true, "sb_interaction": true,
        "sb_intro": false, "sb_outro": false, "sb_music_offtopic": false
    ]

    private func installScripts() {
        UserDefaults.standard.register(defaults: Self.settingDefaults)
        let ucc = webView.configuration.userContentController
        ucc.removeAllUserScripts()

        var cfg: [String: Any] = ["speed": 1]
        for key in Self.settingDefaults.keys { cfg[key] = UserDefaults.standard.bool(forKey: key) }
        if let data = try? JSONSerialization.data(withJSONObject: cfg),
           let json = String(data: data, encoding: .utf8) {
            ucc.addUserScript(WKUserScript(source: "window.__tubefreeCfg = \(json);",
                                           injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        if let url = Bundle.main.url(forResource: "adblock", withExtension: "js"),
           let js = try? String(contentsOf: url, encoding: .utf8) {
            ucc.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        ucc.addUserScript(WKUserScript(source: Self.pipScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false))
    }

    /// Thirret kur ndryshohen cilësimet: rinstalon skriptet dhe rifreskon faqen.
    func applySettings() {
        installScripts()
        if webView.url != nil { webView.reload() }
    }

    // MARK: - Navigimi

    func open(_ url: URL) {
        isPresented = true
        if webView.url != url { webView.load(URLRequest(url: url)) }
    }

    /// Hap një adresë ose kërkon në YouTube.
    func open(input: String) {
        guard let url = VideoLink.url(forInput: input) else { return }
        open(url)
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reloadOrStop() {
        if isLoading { webView.stopLoading() } else { webView.reload() }
    }

    // MARK: - Biblioteka

    func toggle(_ kind: Library.Kind) {
        guard let page = currentPage, let library else { return }
        let added = library.toggle(page, in: kind)
        switch kind {
        case .favorites:
            message = added ? String(localized: "Added to Favorites") : String(localized: "Removed from Favorites")
        case .watchLater:
            message = added ? String(localized: "Added to Watch Later") : String(localized: "Removed from Watch Later")
        case .history:
            break
        }
    }

    private func titleChanged(_ newTitle: String) {
        title = newTitle
        if let page = currentPage, !newTitle.isEmpty { library?.addToHistory(page) }
    }

    // MARK: - Picture in Picture

    func togglePiP() {
        webView.evaluateJavaScript("window.__onixPiP ? window.__onixPiP('toggle') : 'none'",
                                   completionHandler: { [weak self] value, _ in
            guard let state = value as? String else { return }
            Task { @MainActor in
                switch state {
                case "none": self?.message = String(localized: "Play a video first")
                case "unsupported": self?.message = String(localized: "Picture in Picture is not available for this video")
                default: break
                }
            }
        })
    }

    /// Kur del nga app-i ndërsa luhet një video, kalon vetë në PiP.
    func appWillResignActive() {
        guard UserDefaults.standard.object(forKey: "autoPiP") as? Bool ?? true else { return }
        webView.evaluateJavaScript("window.__onixPiP ? window.__onixPiP('auto') : 'none'", completionHandler: nil)
    }

    /// Injektohet në çdo faqe dhe iframe: lejon PiP te çdo <video> dhe jep funksionin __onixPiP.
    private static let pipScript = #"""
    (function () {
      if (window.__onixPiP) return;
      function fix(v) {
        try {
          if (v.hasAttribute('disablepictureinpicture')) v.removeAttribute('disablepictureinpicture');
          v.disablePictureInPicture = false;
          v.setAttribute('playsinline', '');
        } catch (e) {}
      }
      var pending = false;
      function scan() {
        pending = false;
        var list = document.querySelectorAll('video');
        for (var i = 0; i < list.length; i++) fix(list[i]);
      }
      scan();
      new MutationObserver(function () {
        if (!pending) { pending = true; setTimeout(scan, 500); }
      }).observe(document.documentElement, { childList: true, subtree: true });

      function pickVideo() {
        var list = Array.prototype.slice.call(document.querySelectorAll('video'));
        var playing = list.filter(function (v) { return !v.paused; });
        if (playing.length) return playing[0];
        list.sort(function (a, b) { return b.clientWidth * b.clientHeight - a.clientWidth * a.clientHeight; });
        return list[0] || null;
      }

      window.__onixPiP = function (mode) {
        var v = pickVideo();
        if (!v) {
          for (var i = 0; i < window.frames.length; i++) {
            try { window.frames[i].postMessage({ onixPiP: mode }, '*'); } catch (e) {}
          }
          return window.frames.length ? 'frames' : 'none';
        }
        fix(v);
        if (typeof v.webkitSetPresentationMode !== 'function') return 'unsupported';
        var inPiP = v.webkitPresentationMode === 'picture-in-picture';
        if (mode === 'auto') {
          if (v.paused || inPiP) return 'skip';
          v.webkitSetPresentationMode('picture-in-picture');
          return 'pip';
        }
        if (inPiP) { v.webkitSetPresentationMode('inline'); return 'inline'; }
        if (v.webkitSupportsPresentationMode && !v.webkitSupportsPresentationMode('picture-in-picture')) return 'unsupported';
        if (v.paused) { try { v.play(); } catch (e) {} }
        v.webkitSetPresentationMode('picture-in-picture');
        return 'pip';
      };

      window.addEventListener('message', function (e) {
        if (e.data && e.data.onixPiP) window.__onixPiP(e.data.onixPiP);
      });
    })();
    """#
}

// MARK: - WebKit delegates

extension BrowserController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url, let scheme = url.scheme?.lowercased() else { return .allow }
        if ["http", "https", "about", "blob", "data", "javascript"].contains(scheme) { return .allow }
        // mailto:, tel: hapen jashtë; linket "Hap në app-in YouTube" etj. injorohen që të mbetesh në OnixTube.
        if ["mailto", "tel", "sms"].contains(scheme) { _ = await UIApplication.shared.open(url) }
        return .cancel
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // Dritaret e reja (target=_blank, hyrja me Google) hapen në të njëjtin shfletues.
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
