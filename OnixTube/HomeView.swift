import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var player: PlayerController
    @State private var query = ""
    @State private var activeQuery = ""      // bosh = në trend
    @State private var videos: [Video] = []
    @State private var nextPage: String?
    @State private var isLoading = false
    @State private var error: String?
    @State private var playlistTarget: Video?

    var body: some View {
        NavigationStack {
            Group {
                if videos.isEmpty && !isLoading {
                    emptyState
                } else {
                    List {
                        ForEach(videos) { video in
                            VideoListRow(video: video, list: videos, playlistTarget: $playlistTarget)
                                .onAppear { if video.id == videos.last?.id { loadMore() } }
                        }
                        if isLoading {
                            HStack { Spacer(); ProgressView(); Spacer() }
                                .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain)
                    .refreshable { await reload() }
                }
            }
            .navigationTitle(activeQuery.isEmpty ? Text("Trending") : Text(activeQuery))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: Text("Search or paste a YouTube link"))
            .onSubmit(of: .search) { submit() }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { pasteLink() } label: { Image(systemName: "doc.on.clipboard") }
                        .accessibilityLabel(Text("Paste link"))
                }
            }
            .sheet(item: $playlistTarget) { AddToPlaylistSheet(video: $0) }
            .task { if videos.isEmpty { await reload() } }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "play.rectangle.on.rectangle")
                .font(.system(size: 46))
                .foregroundColor(.onix)
            Text("Watch anything in Picture in Picture")
                .font(.headline)
            Text(error ?? String(localized: "Search above, or copy a YouTube link and tap Paste."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button { pasteLink() } label: {
                Label("Paste link", systemImage: "doc.on.clipboard")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }

    // MARK: - Veprimet

    private func submit() {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if text.contains("/"), let id = VideoLink.videoID(from: text) {
            openVideo(id)
            return
        }
        activeQuery = text
        Task { await reload() }
    }

    private func pasteLink() {
        guard let text = UIPasteboard.general.string, let id = VideoLink.videoID(from: text) else {
            player.message = String(localized: "No YouTube link in the clipboard")
            return
        }
        openVideo(id)
    }

    private func openVideo(_ id: String) {
        Task {
            let video = await YouTubeAPI.details(for: id)
            player.play(video)
        }
    }

    private func reload() async {
        nextPage = nil
        await load(reset: true)
    }

    private func loadMore() {
        guard nextPage != nil, !isLoading else { return }
        Task { await load(reset: false) }
    }

    private func load(reset: Bool) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let page = activeQuery.isEmpty
                ? try await YouTubeAPI.trending(pageToken: reset ? nil : nextPage)
                : try await YouTubeAPI.search(activeQuery, pageToken: reset ? nil : nextPage)
            videos = reset ? page.videos : videos + page.videos.filter { v in !videos.contains { $0.id == v.id } }
            nextPage = page.nextPageToken
            error = nil
        } catch {
            if reset { videos = [] }
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Rreshtat e videove

struct VideoRow: View {
    let video: Video

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: video.thumbnail) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.white.opacity(0.08)
            }
            .frame(width: 128, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(video.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                if !video.channel.isEmpty {
                    Text(video.channel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

/// Rresht që luan videon kur e prek, me menu të gjatë (shtyp e mbaj) dhe swipe.
struct VideoListRow: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: Library
    let video: Video
    let list: [Video]
    @Binding var playlistTarget: Video?

    var body: some View {
        Button { player.play(video, in: list) } label: { VideoRow(video: video) }
            .buttonStyle(.plain)
            .contextMenu { menu }
            .swipeActions(edge: .leading) {
                Button { player.addToQueue(video) } label: { Label("Up Next", systemImage: "text.badge.plus") }
                    .tint(.onix)
            }
            .swipeActions(edge: .trailing) {
                Button { library.toggleFavorite(video) } label: {
                    Label("Favorite", systemImage: library.isFavorite(video) ? "heart.slash" : "heart")
                }
                .tint(.pink)
            }
    }

    @ViewBuilder private var menu: some View {
        Button { player.play(video, in: list) } label: { Label("Play", systemImage: "play") }
        Button { player.addToQueue(video) } label: { Label("Add to Up Next", systemImage: "text.badge.plus") }
        Button { library.toggleFavorite(video) } label: {
            if library.isFavorite(video) { Label("Remove from Favorites", systemImage: "heart.slash") }
            else { Label("Add to Favorites", systemImage: "heart") }
        }
        Button { playlistTarget = video } label: { Label("Add to Playlist…", systemImage: "music.note.list") }
        ShareLink(item: video.watchURL) { Label("Share", systemImage: "square.and.arrow.up") }
    }
}
