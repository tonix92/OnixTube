import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var library: Library
    @State private var showNewPlaylist = false
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        SimpleVideoList(title: "Favorites", videos: library.favorites,
                                        onDelete: { library.removeFavorites(at: $0) })
                    } label: {
                        row("heart.fill", Text("Favorites"), library.favorites.count)
                    }
                    NavigationLink {
                        SimpleVideoList(title: "History", videos: library.history, onDelete: nil,
                                        clear: { library.clearHistory() })
                    } label: {
                        row("clock.arrow.circlepath", Text("History"), library.history.count)
                    }
                }

                Section("Playlists") {
                    ForEach(library.playlists) { p in
                        NavigationLink {
                            PlaylistDetailView(playlistID: p.id)
                        } label: {
                            row("music.note.list", Text(verbatim: p.name), p.videos.count)
                        }
                    }
                    .onDelete { library.deletePlaylists(at: $0) }

                    Button {
                        newName = ""
                        showNewPlaylist = true
                    } label: {
                        Label("New playlist", systemImage: "plus")
                    }
                }
            }
            .navigationTitle("Library")
            .alert("New playlist", isPresented: $showNewPlaylist) {
                TextField("Name", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Create") { library.createPlaylist(named: newName) }
            }
        }
    }

    private func row(_ icon: String, _ title: Text, _ count: Int) -> some View {
        HStack {
            Label { title } icon: { Image(systemName: icon).foregroundColor(.onix) }
            Spacer()
            Text("\(count)").foregroundStyle(.secondary)
        }
    }
}

struct SimpleVideoList: View {
    @EnvironmentObject private var player: PlayerController
    let title: LocalizedStringKey
    let videos: [Video]
    var onDelete: ((IndexSet) -> Void)?
    var clear: (() -> Void)?
    @State private var playlistTarget: Video?

    var body: some View {
        Group {
            if videos.isEmpty {
                Text("Nothing here yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(videos) { v in
                        VideoListRow(video: v, list: videos, playlistTarget: $playlistTarget)
                    }
                    .onDelete(perform: onDelete)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                if !videos.isEmpty {
                    Button { player.play(videos[0], in: videos) } label: { Image(systemName: "play.fill") }
                        .accessibilityLabel(Text("Play all"))
                }
                if let clear, !videos.isEmpty {
                    Button("Clear", role: .destructive, action: clear)
                }
            }
        }
        .sheet(item: $playlistTarget) { AddToPlaylistSheet(video: $0) }
    }
}

struct PlaylistDetailView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: PlayerController
    let playlistID: UUID
    @State private var playlistTarget: Video?
    @State private var showRename = false
    @State private var newName = ""

    var body: some View {
        let playlist = library.playlist(playlistID)
        let videos = playlist?.videos ?? []

        List {
            if !videos.isEmpty {
                HStack(spacing: 12) {
                    Button { player.play(videos[0], in: videos) } label: {
                        Label("Play", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        let shuffled = videos.shuffled()
                        player.play(shuffled[0], in: shuffled)
                    } label: {
                        Label("Shuffle", systemImage: "shuffle").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .listRowSeparator(.hidden)
            } else {
                Text("Add videos with a long press → Add to Playlist…")
                    .foregroundStyle(.secondary)
            }

            ForEach(videos) { v in
                VideoListRow(video: v, list: videos, playlistTarget: $playlistTarget)
            }
            .onDelete { library.removeVideos(at: $0, from: playlistID) }
            .onMove { library.moveVideos(from: $0, to: $1, in: playlistID) }
        }
        .listStyle(.plain)
        .navigationTitle(playlist?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    newName = playlist?.name ?? ""
                    showRename = true
                } label: { Image(systemName: "pencil") }
                .accessibilityLabel(Text("Rename"))
                EditButton()
            }
        }
        .alert("Rename playlist", isPresented: $showRename) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { library.renamePlaylist(playlistID, to: newName) }
        }
        .sheet(item: $playlistTarget) { AddToPlaylistSheet(video: $0) }
    }
}

struct AddToPlaylistSheet: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss
    let video: Video
    @State private var showNew = false
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                Button {
                    newName = ""
                    showNew = true
                } label: {
                    Label("New playlist", systemImage: "plus")
                }
                ForEach(library.playlists) { p in
                    Button {
                        add(to: p.id, name: p.name)
                    } label: {
                        HStack {
                            Text(p.name)
                            Spacer()
                            if p.videos.contains(where: { $0.id == video.id }) {
                                Image(systemName: "checkmark").foregroundColor(.onix)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
            .navigationTitle("Add to Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .alert("New playlist", isPresented: $showNew) {
                TextField("Name", text: $newName)
                Button("Cancel", role: .cancel) {}
                Button("Create") {
                    let p = library.createPlaylist(named: newName)
                    add(to: p.id, name: p.name)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func add(to id: UUID, name: String) {
        library.add(video, to: id)
        player.message = String(localized: "Added to \(name)")
        dismiss()
    }
}
