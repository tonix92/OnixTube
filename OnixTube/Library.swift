import Foundation

/// Të preferuarat, playlist-at dhe historiku, të ruajtura vetëm në telefon.
final class Library: ObservableObject {
    @Published private(set) var favorites: [Video] = []
    @Published private(set) var playlists: [Playlist] = []
    @Published private(set) var history: [Video] = []

    private struct Stored: Codable {
        var favorites: [Video]
        var playlists: [Playlist]
        var history: [Video]
    }

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("library.json")
    }()

    init() { load() }

    // MARK: Të preferuarat
    func isFavorite(_ v: Video) -> Bool { favorites.contains { $0.id == v.id } }

    func toggleFavorite(_ v: Video) {
        if let i = favorites.firstIndex(where: { $0.id == v.id }) { favorites.remove(at: i) }
        else { favorites.insert(v, at: 0) }
        save()
    }

    func removeFavorites(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets); save()
    }

    // MARK: Playlist-at
    @discardableResult
    func createPlaylist(named name: String) -> Playlist {
        let p = Playlist(name: name.isEmpty ? String(localized: "New playlist") : name)
        playlists.append(p); save()
        return p
    }

    func renamePlaylist(_ id: UUID, to name: String) {
        guard let i = playlists.firstIndex(where: { $0.id == id }), !name.isEmpty else { return }
        playlists[i].name = name; save()
    }

    func deletePlaylists(at offsets: IndexSet) {
        playlists.remove(atOffsets: offsets); save()
    }

    func add(_ v: Video, to id: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == id }),
              !playlists[i].videos.contains(where: { $0.id == v.id }) else { return }
        playlists[i].videos.append(v); save()
    }

    func removeVideos(at offsets: IndexSet, from id: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == id }) else { return }
        playlists[i].videos.remove(atOffsets: offsets); save()
    }

    func moveVideos(from source: IndexSet, to destination: Int, in id: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == id }) else { return }
        playlists[i].videos.move(fromOffsets: source, toOffset: destination); save()
    }

    func playlist(_ id: UUID) -> Playlist? { playlists.first { $0.id == id } }

    // MARK: Historiku
    func addToHistory(_ v: Video) {
        history.removeAll { $0.id == v.id }
        history.insert(v, at: 0)
        if history.count > 200 { history.removeLast(history.count - 200) }
        save()
    }

    func clearHistory() { history = []; save() }

    // MARK: Ruajtja
    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let s = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        favorites = s.favorites; playlists = s.playlists; history = s.history
    }

    private func save() {
        let s = Stored(favorites: favorites, playlists: playlists, history: history)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: fileURL, options: .atomic) }
    }
}
