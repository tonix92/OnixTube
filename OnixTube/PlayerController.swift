import SwiftUI
import UIKit
import WebKit

/// Player-i zyrtar i YouTube (IFrame Player API) brenda një WKWebView,
/// me radhë videosh, shpejtësi, sleep timer dhe Picture-in-Picture.
@MainActor
final class PlayerController: NSObject, ObservableObject {
    let webView: WKWebView
    weak var library: Library?

    @Published private(set) var current: Video?
    @Published private(set) var queue: [Video] = []
    @Published private(set) var index = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var speed: Double = 1
    @Published private(set) var sleepMinutes = 0
    @Published var message: String?

    private var embedFrame: WKFrameInfo?
    private var sleepTimer: Timer?

    var hasNext: Bool { index + 1 < queue.count }
    var hasPrevious: Bool { index > 0 }

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        let ucc = webView.configuration.userContentController
        let proxy = WeakMessageProxy(self)
        ucc.add(proxy, name: "onix")
        // Një skript i vogël në një "botë" të izoluar vetëm për të gjetur frame-in e player-it,
        // që butoni PiP të funksionojë. Nuk ndryshon asgjë te player-i.
        ucc.add(proxy, contentWorld: .defaultClient, name: "onixFrame")
        ucc.addUserScript(WKUserScript(source: Self.frameScript, injectionTime: .atDocumentEnd,
                                       forMainFrameOnly: false, in: .defaultClient))

        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.loadHTMLString(Self.html, baseURL: URL(string: Config.website))
    }

    // MARK: - Kontrollet

    func play(_ video: Video, in list: [Video]? = nil) {
        let list = list ?? [video]
        queue = list
        index = list.firstIndex(where: { $0.id == video.id }) ?? 0
        start(queue[index])
    }

    func addToQueue(_ video: Video) {
        if current == nil { play(video); return }
        guard !queue.contains(where: { $0.id == video.id }) else { return }
        queue.append(video)
        message = String(localized: "Added to Up Next")
    }

    func playFromQueue(at i: Int) {
        guard queue.indices.contains(i) else { return }
        index = i
        start(queue[i])
    }

    func next() { if hasNext { playFromQueue(at: index + 1) } }
    func previous() {
        if currentTime > 5 || !hasPrevious { seek(to: 0) } else { playFromQueue(at: index - 1) }
    }

    func togglePlay() { js(isPlaying ? "cmd('pause')" : "cmd('play')") }
    func seek(by seconds: Double) { js("cmd('seekBy', \(seconds))") }
    func seek(to seconds: Double) { js("cmd('seekTo', \(seconds))") }

    func setSpeed(_ value: Double) {
        speed = value
        js("cmd('rate', \(value))")
    }

    func close() {
        js("cmd('stop')")
        current = nil
        queue = []
        isPlaying = false
        setSleep(minutes: 0)
    }

    func setSleep(minutes: Int) {
        sleepTimer?.invalidate()
        sleepTimer = nil
        sleepMinutes = minutes
        guard minutes > 0 else { return }
        message = String(localized: "Playback will stop in \(minutes) min")
        sleepTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(minutes * 60), repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.js("cmd('pause')")
                self?.sleepMinutes = 0
            }
        }
    }

    // MARK: - Picture in Picture

    func togglePiP() {
        guard let frame = embedFrame else {
            message = String(localized: "Start a video first")
            return
        }
        webView.evaluateJavaScript(Self.pipScript, in: frame, in: .defaultClient) { [weak self] result in
            if case .success(let value) = result, (value as? String) == "unsupported" {
                Task { @MainActor in
                    self?.message = String(localized: "Picture in Picture is not available for this video")
                }
            }
        }
    }

    func appWillResignActive() {
        guard isPlaying, let frame = embedFrame,
              UserDefaults.standard.object(forKey: "autoPiP") as? Bool ?? true else { return }
        webView.evaluateJavaScript(Self.enterPiPScript, in: frame, in: .defaultClient, completionHandler: nil)
    }

    // MARK: - Private

    private func start(_ video: Video) {
        current = video
        currentTime = 0
        duration = 0
        library?.addToHistory(video)
        js("load('\(video.id)')")
        if speed != 1 { js("cmd('rate', \(speed))") }
    }

    private func js(_ code: String) {
        webView.evaluateJavaScript(code, completionHandler: nil)
    }

    fileprivate func handle(_ msg: WKScriptMessage) {
        if msg.name == "onixFrame" {
            embedFrame = msg.frameInfo
            return
        }
        guard let body = msg.body as? [String: Any], let event = body["event"] as? String else { return }
        switch event {
        case "state":
            let state = body["state"] as? Int ?? -1
            if state == 1 { isPlaying = true; if speed != 1 { js("cmd('rate', \(speed))") } }
            if state == 2 || state == 0 { isPlaying = false }
            if state == 0 { next() }
        case "time":
            currentTime = body["t"] as? Double ?? currentTime
            duration = body["d"] as? Double ?? duration
        case "error":
            let code = body["code"] as? Int ?? 0
            if code == 101 || code == 150 || code == 152 || code == 153 {
                message = String(localized: "The owner of this video doesn't allow playback in other apps")
            } else {
                message = String(localized: "This video can't be played")
            }
            if hasNext { next() }
        default:
            break
        }
    }

    // MARK: - HTML dhe skriptet

    private static let html = #"""
    <!DOCTYPE html>
    <html><head>
    <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
    <style>
      html,body{margin:0;height:100%;background:#000;overflow:hidden}
      #player{position:absolute;top:0;left:0;width:100%;height:100%}
    </style>
    </head><body>
    <div id="player"></div>
    <script>
      var player = null, ready = false, pending = null;
      function post(m) { try { window.webkit.messageHandlers.onix.postMessage(m); } catch (e) {} }
      function onYouTubeIframeAPIReady() {
        player = new YT.Player('player', {
          width: '100%', height: '100%',
          playerVars: { playsinline: 1, rel: 0, origin: location.origin },
          events: {
            onReady: function () { ready = true; if (pending) { load(pending); pending = null; } },
            onStateChange: function (e) { post({ event: 'state', state: e.data }); },
            onError: function (e) { post({ event: 'error', code: e.data }); }
          }
        });
      }
      function load(id) {
        if (!ready) { pending = id; return; }
        player.loadVideoById(id);
      }
      function cmd(name, arg) {
        if (!ready) return;
        switch (name) {
          case 'play': player.playVideo(); break;
          case 'pause': player.pauseVideo(); break;
          case 'stop': player.stopVideo(); break;
          case 'rate': player.setPlaybackRate(arg); break;
          case 'seekBy': player.seekTo(Math.max(0, player.getCurrentTime() + arg), true); break;
          case 'seekTo': player.seekTo(arg, true); break;
        }
      }
      setInterval(function () {
        if (ready && player.getCurrentTime && player.getPlayerState() === 1) {
          post({ event: 'time', t: player.getCurrentTime(), d: player.getDuration() });
        }
      }, 1000);
    </script>
    <script src="https://www.youtube.com/iframe_api"></script>
    </body></html>
    """#

    /// Ekzekutohet në çdo frame, në botën e izoluar. Lajmëron app-in kur gjen player-in e YouTube.
    private static let frameScript = #"""
    if (window.top !== window && /(^|\.)youtube(-nocookie)?\.com$/.test(location.hostname)
        && location.pathname.indexOf('/embed/') === 0) {
      window.webkit.messageHandlers.onixFrame.postMessage('ready');
    }
    """#

    private static let pipScript = #"""
    (function () {
      var v = document.querySelector('video');
      if (!v || typeof v.webkitSetPresentationMode !== 'function') return 'unsupported';
      if (v.webkitPresentationMode === 'picture-in-picture') { v.webkitSetPresentationMode('inline'); return 'inline'; }
      if (!v.webkitSupportsPresentationMode('picture-in-picture')) return 'unsupported';
      v.webkitSetPresentationMode('picture-in-picture');
      return 'pip';
    })()
    """#

    private static let enterPiPScript = #"""
    (function () {
      var v = document.querySelector('video');
      if (v && !v.paused && v.webkitPresentationMode !== 'picture-in-picture'
          && v.webkitSupportsPresentationMode && v.webkitSupportsPresentationMode('picture-in-picture')) {
        v.webkitSetPresentationMode('picture-in-picture');
      }
      return 'ok';
    })()
    """#
}

// MARK: - WebKit delegates

extension PlayerController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        // Faqja jonë dhe iframe-i i player-it lejohen. Çdo klikim tjetër (logo, titulli) hapet në YouTube/Safari.
        guard let url = navigationAction.request.url, url.scheme == "https" || url.scheme == "http" else { return .allow }
        let isMain = navigationAction.targetFrame?.isMainFrame ?? true
        let isOurPage = url.host == URL(string: Config.website)?.host
        if isMain && (navigationAction.navigationType == .linkActivated || !isOurPage) {
            _ = await UIApplication.shared.open(url)
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { UIApplication.shared.open(url) }
        return nil
    }
}

/// Shmang ciklin e memories mes WKUserContentController dhe controller-it.
@MainActor
private final class WeakMessageProxy: NSObject, WKScriptMessageHandler {
    weak var target: PlayerController?
    init(_ target: PlayerController) { self.target = target }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.handle(message)
    }
}

struct PlayerWebView: UIViewRepresentable {
    let player: PlayerController
    func makeUIView(context: Context) -> WKWebView { player.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
