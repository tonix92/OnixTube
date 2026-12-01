import SwiftUI
import UIKit

struct BrowserScreen: View {
    @EnvironmentObject private var browser: BrowserController
    @EnvironmentObject private var library: Library

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ZStack(alignment: .top) {
                WebViewContainer(webView: browser.webView)
                if browser.isLoading {
                    ProgressView(value: browser.progress)
                        .progressViewStyle(.linear)
                        .tint(.onix)
                }
            }
            bottomBar
        }
        .background(Color.black.ignoresSafeArea())
        .overlay(alignment: .bottom) { ToastView().padding(.bottom, 70) }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button { browser.isPresented = false } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.1), in: Circle())
            }
            .accessibilityLabel(Text("Close"))

            VStack(alignment: .leading, spacing: 1) {
                Text(browser.title.isEmpty ? "OnixTube" : browser.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if let host = browser.currentPage?.host, !host.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill").font(.system(size: 9))
                        Text(host).lineLimit(1)
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)

            Button { browser.reloadOrStop() } label: {
                Image(systemName: browser.isLoading ? "xmark.circle" : "arrow.clockwise")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel(Text("Reload"))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(white: 0.06))
    }

    private var bottomBar: some View {
        HStack {
            barButton("chevron.backward", "Back") { browser.goBack() }
                .disabled(!browser.canGoBack)
                .opacity(browser.canGoBack ? 1 : 0.35)
            Spacer()
            barButton("chevron.forward", "Forward") { browser.goForward() }
                .disabled(!browser.canGoForward)
                .opacity(browser.canGoForward ? 1 : 0.35)
            Spacer()
            Button { browser.togglePiP() } label: {
                Label("PiP", systemImage: "pip.enter")
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.onix, in: Capsule())
                    .foregroundColor(.black)
            }
            Spacer()
            barButton(library.contains(browser.url, in: .favorites) ? "heart.fill" : "heart", "Favorite") {
                browser.toggle(.favorites)
            }
            .foregroundColor(library.contains(browser.url, in: .favorites) ? .pink : .white)
            Spacer()
            Menu {
                Button { browser.toggle(.watchLater) } label: {
                    if library.contains(browser.url, in: .watchLater) {
                        Label("Remove from Watch Later", systemImage: "bookmark.slash")
                    } else {
                        Label("Add to Watch Later", systemImage: "bookmark")
                    }
                }
                if let url = browser.url {
                    ShareLink(item: url) { Label("Share", systemImage: "square.and.arrow.up") }
                    Button {
                        UIPasteboard.general.url = url
                        browser.message = String(localized: "Link copied")
                    } label: { Label("Copy Link", systemImage: "doc.on.doc") }
                    Button { UIApplication.shared.open(url) } label: {
                        Label("Open in Safari", systemImage: "safari")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 21))
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel(Text("More"))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(Color(white: 0.06))
    }

    private func barButton(_ icon: String, _ label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .frame(width: 40, height: 40)
        }
        .accessibilityLabel(Text(label))
    }
}

struct ToastView: View {
    @EnvironmentObject private var browser: BrowserController

    var body: some View {
        Group {
            if let msg = browser.message {
                Text(msg)
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: browser.message)
        .task(id: browser.message) {
            guard browser.message != nil else { return }
            do {
                try await Task.sleep(nanoseconds: 2_500_000_000)
                browser.message = nil
            } catch {}
        }
    }
}
