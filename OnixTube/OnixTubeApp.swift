import SwiftUI
import AVFoundation

extension Color {
    /// Ngjyra e markës: vjollcë e lehtë mbi sfond oniks të zi.
    static let onix = Color(red: 0.66, green: 0.55, blue: 0.98)
}

@main
struct OnixTubeApp: App {
    @StateObject private var library = Library()
    @StateObject private var browser = BrowserController()

    init() {
        // Zëri luan edhe me çelësin e heshtjes, dhe PiP vazhdon kur del nga app-i.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(browser)
                .onAppear {
                    browser.library = library
                    // Për screenshot-e: "-OnixOpenURL <link>" hap direkt një faqe.
                    if let s = UserDefaults.standard.string(forKey: "OnixOpenURL"), let u = URL(string: s) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { browser.open(u) }
                    }
                }
                .onOpenURL { url in
                    // onixtube://open?url=<link>
                    let text = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                        .queryItems?.first(where: { $0.name == "url" })?.value ?? ""
                    if let target = VideoLink.url(forInput: text) { browser.open(target) }
                }
                .tint(.onix)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var browser: BrowserController
    @EnvironmentObject private var library: Library
    @Environment(\.scenePhase) private var scenePhase
    // Skeda fillestare; mund të zgjidhet me argumentin "-OnixTab 1" (për screenshot-e).
    @State private var tab = UserDefaults.standard.integer(forKey: "OnixTab")

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Home", systemImage: "square.grid.2x2") }
                .tag(0)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(1)
        }
        .overlay(alignment: .bottom) { ToastView().padding(.bottom, 70) }
        .fullScreenCover(isPresented: $browser.isPresented) {
            BrowserScreen()
                .environmentObject(browser)
                .environmentObject(library)
                .preferredColorScheme(.dark)
                .tint(.onix)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .inactive { browser.appWillResignActive() }
        }
    }
}
