import SwiftUI
import AVFoundation

extension Color {
    /// Ngjyra e markës: vjollcë e lehtë mbi sfond oniks të zi.
    static let onix = Color(red: 0.66, green: 0.55, blue: 0.98)
}

@main
struct OnixTubeApp: App {
    @StateObject private var library = Library()
    @StateObject private var player = PlayerController()

    init() {
        // Zëri luan edhe me çelësin e heshtjes, dhe PiP vazhdon kur del nga app-i.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(player)
                .onAppear { player.library = library }
                .onOpenURL { url in
                    // onixtube://open?url=<link>  ose  onixtube://<videoID>
                    let text = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                        .queryItems?.first(where: { $0.name == "url" })?.value ?? url.host ?? ""
                    guard let id = VideoLink.videoID(from: text) else { return }
                    Task {
                        let video = await YouTubeAPI.details(for: id)
                        player.play(video)
                    }
                }
                .tint(.onix)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var player: PlayerController
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            if player.current != nil {
                PlayerPanel()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            TabView {
                HomeView()
                    .tabItem { Label("Home", systemImage: "play.rectangle.on.rectangle") }
                LibraryView()
                    .tabItem { Label("Library", systemImage: "rectangle.stack") }
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "gearshape") }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: player.current?.id)
        .overlay(alignment: .bottom) { ToastView() }
        .onChange(of: scenePhase) { phase in
            if phase == .inactive { player.appWillResignActive() }
        }
    }
}

struct ToastView: View {
    @EnvironmentObject private var player: PlayerController

    var body: some View {
        Group {
            if let msg = player.message {
                Text(msg)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 64)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: player.message)
        .task(id: player.message) {
            guard player.message != nil else { return }
            do {
                try await Task.sleep(nanoseconds: 2_500_000_000)
                player.message = nil
            } catch {}
        }
    }
}
