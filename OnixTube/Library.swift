import Foundation

/// Të preferuarat, "Shiko më vonë" dhe historiku – të ruajtura vetëm në pajisje.
final class Library: ObservableObject {
    enum Kind: String, Hashable, CaseIterable, Codable {
        case favorites, watchLater, history
    }

    @Published private(set) var favorites: [SavedPage] = []
    @Published private(set) var watchLater: [SavedPage] = []
    @Published private(set) var history: [SavedPage] = []

    private struct Stored: Codable {
        var favorites: [SavedPage]
        var watchLater: [SavedPage]
        var history: [SavedPage]
    }

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("library-v2.json")
    }()

    init() { load() }

    func items(_ kind: Kind) -> [SavedPage] {
        switch kind {
        case .favorites: return favorites
        case .watchLater: return watchLater
        case .history: return history
        }
    }

    func contains(_ url: URL?, in kind: Kind) -> Bool {
        guard let url else { return false }
        return items(kind).contains { $0.url == url }
    }

    /// Shton ose heq një faqe. Kthen `true` nëse u shtua.
    @discardableResult
    func toggle(_ page: SavedPage, in kind: Kind) -> Bool {
        var added = false
        mutate(kind) { list in
            if let i = list.firstIndex(where: { $0.url == page.url }) {
                list.remove(at: i)
            } else {
                var p = page
                p.date = Date()
                list.insert(p, at: 0)
                added = true
            }
        }
        return added
    }

    func remove(at offsets: IndexSet, from kind: Kind) {
        mutate(kind) { $0.remove(atOffsets: offsets) }
    }

    func clear(_ kind: Kind) {
        mutate(kind) { $0.removeAll() }
    }

    func addToHistory(_ page: SavedPage) {
        guard page.url.scheme?.hasPrefix("http") == true, !page.title.isEmpty else { return }
        mutate(.history) { list in
            if let first = list.first, first.url == page.url {
                list[0].title = page.title
                return
            }
            list.removeAll { $0.url == page.url }
            list.insert(page, at: 0)
            if list.count > 300 { list.removeLast(list.count - 300) }
        }
    }

    // MARK: - Ruajtja

    private func mutate(_ kind: Kind, _ change: (inout [SavedPage]) -> Void) {
        switch kind {
        case .favorites: change(&favorites)
        case .watchLater: change(&watchLater)
        case .history: change(&history)
        }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let s = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        favorites = s.favorites
        watchLater = s.watchLater
        history = s.history
    }

    private func save() {
        let s = Stored(favorites: favorites, watchLater: watchLater, history: history)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: fileURL, options: .atomic) }
    }
}
