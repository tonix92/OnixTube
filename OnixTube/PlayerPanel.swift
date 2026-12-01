import SwiftUI

struct PlayerPanel: View {
    @EnvironmentObject private var player: PlayerController
    @EnvironmentObject private var library: Library
    @State private var showQueue = false

    private let speeds: [Double] = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]
    private let sleepOptions = [0, 15, 30, 45, 60, 90]

    var body: some View {
        VStack(spacing: 10) {
            PlayerWebView(player: player)
                .aspectRatio(16 / 9, contentMode: .fit)
                .background(Color.black)

            if let video = player.current {
                info(video)
                progress
                transport
                extras
            }
        }
        .padding(.bottom, 10)
        .background(Color(white: 0.07))
        .sheet(isPresented: $showQueue) { QueueView() }
    }

    private func info(_ video: Video) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(video.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                if !video.channel.isEmpty {
                    Text(video.channel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Button { library.toggleFavorite(video) } label: {
                Image(systemName: library.isFavorite(video) ? "heart.fill" : "heart")
            }
            .accessibilityLabel(Text("Favorite"))
            ShareLink(item: video.watchURL) { Image(systemName: "square.and.arrow.up") }
            Button { player.close() } label: { Image(systemName: "xmark") }
                .accessibilityLabel(Text("Close player"))
        }
        .font(.body)
        .padding(.horizontal)
    }

    private var progress: some View {
        HStack(spacing: 8) {
            Text(format(player.currentTime))
            ProgressView(value: player.duration > 0 ? min(player.currentTime / player.duration, 1) : 0)
            Text(format(player.duration))
        }
        .font(.caption2.monospacedDigit())
        .foregroundStyle(.secondary)
        .padding(.horizontal)
    }

    private var transport: some View {
        HStack {
            control("backward.end.fill", "Previous") { player.previous() }
            Spacer()
            control("gobackward.10", "Back 10 seconds") { player.seek(by: -10) }
            Spacer()
            Button { player.togglePlay() } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 44))
            }
            .accessibilityLabel(player.isPlaying ? Text("Pause") : Text("Play"))
            Spacer()
            control("goforward.10", "Forward 10 seconds") { player.seek(by: 10) }
            Spacer()
            control("forward.end.fill", "Next") { player.next() }
                .disabled(!player.hasNext)
        }
        .padding(.horizontal, 28)
    }

    private var extras: some View {
        HStack(spacing: 10) {
            Button { player.togglePiP() } label: {
                Label("PiP", systemImage: "pip.enter")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.onix, in: Capsule())
                    .foregroundColor(.black)
            }

            Menu {
                Picker("Speed", selection: Binding(get: { player.speed }, set: { player.setSpeed($0) })) {
                    ForEach(speeds, id: \.self) { s in Text("\(speedText(s))×").tag(s) }
                }
            } label: {
                chip("gauge.with.dots.needle.67percent", "\(speedText(player.speed))×")
            }

            Menu {
                Picker("Sleep timer", selection: Binding(get: { player.sleepMinutes },
                                                         set: { player.setSleep(minutes: $0) })) {
                    ForEach(sleepOptions, id: \.self) { m in
                        if m == 0 { Text("Off").tag(m) } else { Text("\(m) min").tag(m) }
                    }
                }
            } label: {
                chip(player.sleepMinutes > 0 ? "moon.fill" : "moon",
                     player.sleepMinutes > 0 ? "\(player.sleepMinutes)m" : String(localized: "Sleep"))
            }

            Button { showQueue = true } label: {
                chip("list.bullet", "\(player.index + 1)/\(player.queue.count)")
            }
            .accessibilityLabel(Text("Up Next"))
        }
        .padding(.horizontal)
    }

    private func control(_ icon: String, _ label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.title3) }
            .accessibilityLabel(Text(label))
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.footnote.weight(.medium))
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(Color.white.opacity(0.1), in: Capsule())
        .foregroundColor(.primary)
    }

    private func speedText(_ s: Double) -> String {
        s == s.rounded() ? String(Int(s)) : String(s)
    }

    private func format(_ t: Double) -> String {
        guard t.isFinite, t > 0 else { return "0:00" }
        let s = Int(t)
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
                         : String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct QueueView: View {
    @EnvironmentObject private var player: PlayerController
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(player.queue.enumerated()), id: \.offset) { i, video in
                    Button {
                        player.playFromQueue(at: i)
                        dismiss()
                    } label: {
                        HStack {
                            VideoRow(video: video)
                            if i == player.index {
                                Image(systemName: "speaker.wave.2.fill").foregroundColor(.onix)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Up Next")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
