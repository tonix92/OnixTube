import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: Library
    @AppStorage("autoPiP") private var autoPiP = true
    @State private var confirmClear = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Automatic Picture in Picture", isOn: $autoPiP)
                } footer: {
                    Text("When a video is playing and you leave the app, it keeps playing in a small floating window.")
                }

                Section("How to use") {
                    Label("Search, or copy a YouTube link and tap Paste", systemImage: "doc.on.clipboard")
                    Label("Long press a video for Up Next, Favorites and Playlists", systemImage: "hand.tap")
                    Label("Tap PiP to keep watching over other apps", systemImage: "pip.enter")
                }

                Section {
                    Button("Clear watch history", role: .destructive) { confirmClear = true }
                } footer: {
                    Text("Your favorites, playlists and history are stored only on this device.")
                }

                Section("About") {
                    HStack { Text("Version"); Spacer(); Text(version).foregroundStyle(.secondary) }
                    Link("Privacy Policy", destination: Config.privacyPolicyURL)
                    Link("YouTube Terms of Service", destination: Config.youtubeTermsURL)
                    Link("Google Privacy Policy", destination: Config.googlePrivacyURL)
                }

                Section {
                } footer: {
                    Text("OnixTube uses YouTube API Services and the official YouTube player. Videos and ads are provided by YouTube. OnixTube is not affiliated with or endorsed by YouTube or Google.")
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Clear watch history?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear", role: .destructive) { library.clearHistory() }
            }
        }
    }
}
