import SwiftUI
import UIKit

struct Site: Identifiable {
    let id: String
    let name: String
    let subtitle: LocalizedStringKey
    let url: URL
    let symbol: String
    let color: Color

    static let all: [Site] = [
        Site(id: "youtube", name: "YouTube", subtitle: "Optimized",
             url: URL(string: "https://m.youtube.com")!, symbol: "play.rectangle.fill",
             color: Color(red: 0.93, green: 0.20, blue: 0.18)),
        Site(id: "ytmusic", name: "YouTube Music", subtitle: "Optimized",
             url: URL(string: "https://music.youtube.com")!, symbol: "music.note",
             color: Color(red: 0.85, green: 0.15, blue: 0.25)),
        Site(id: "dailymotion", name: "Dailymotion", subtitle: "Browser",
             url: URL(string: "https://www.dailymotion.com")!, symbol: "play.tv.fill",
             color: Color(red: 0.13, green: 0.35, blue: 0.95)),
        Site(id: "twitch", name: "Twitch", subtitle: "Browser",
             url: URL(string: "https://m.twitch.tv")!, symbol: "bubble.left.fill",
             color: Color(red: 0.57, green: 0.27, blue: 1.0)),
        Site(id: "rumble", name: "Rumble", subtitle: "Browser",
             url: URL(string: "https://rumble.com")!, symbol: "play.circle.fill",
             color: Color(red: 0.42, green: 0.73, blue: 0.24)),
        Site(id: "vimeo", name: "Vimeo", subtitle: "Browser",
             url: URL(string: "https://vimeo.com/watch")!, symbol: "film.fill",
             color: Color(red: 0.10, green: 0.68, blue: 0.85))
    ]
}

struct HomeView: View {
    @EnvironmentObject private var browser: BrowserController
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    searchField
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Site.all) { site in
                            SiteTile(site: site) { browser.open(site.url) }
                        }
                    }
                    libraryRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 110)   // hapësirë për shiritin lundrues të tab-eve
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Color.black.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Library.Kind.self) { kind in
                SavedListView(kind: kind)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(verbatim: "OnixTube")
                .font(.system(size: 42, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Image(systemName: "diamond.fill")
                .font(.system(size: 16))
                .foregroundColor(.onix)
                .offset(y: -12)
            Spacer()
        }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("Search or enter URL", text: $query)
                .focused($searchFocused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.webSearch)
                .submitLabel(.go)
                .onSubmit(submit)
            if query.isEmpty {
                Button(action: pasteAndGo) {
                    Image(systemName: "doc.on.clipboard")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel(Text("Paste link"))
            } else {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
        }
        .font(.body)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.08)))
    }

    private var libraryRow: some View {
        HStack(spacing: 12) {
            libraryButton(.favorites, "Favorites", "heart", .pink)
            libraryButton(.watchLater, "Watch Later", "bookmark", .onix)
            libraryButton(.history, "History", "clock", .white)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.08)))
    }

    private func libraryButton(_ kind: Library.Kind, _ title: LocalizedStringKey, _ icon: String, _ tint: Color) -> some View {
        NavigationLink(value: kind) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(tint)
                Text(title)
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func submit() {
        browser.open(input: query)
        query = ""
        searchFocused = false
    }

    private func pasteAndGo() {
        guard let text = UIPasteboard.general.string, text.contains("."),
              let url = VideoLink.url(forInput: text) else {
            browser.message = String(localized: "No link in the clipboard")
            return
        }
        browser.open(url)
    }
}

struct SiteTile: View {
    let site: Site
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: site.name)
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(site.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 20)
                HStack {
                    Spacer()
                    Image(systemName: site.symbol)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 58, height: 58)
                        .background(site.color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: site.name))
    }
}
