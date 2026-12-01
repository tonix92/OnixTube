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
                    Label("Open a site, sign in if you like, and play any video", systemImage: "play.rectangle")
                    Label("Tap PiP to keep watching over other apps", systemImage: "pip.enter")
                    Label("Save videos to Favorites or Watch Later", systemImage: "heart")
                    Label("Search, or paste any video link on the home screen", systemImage: "magnifyingglass")
                }

                Section {
                    Button("Clear watch history", role: .destructive) { confirmClear = true }
                } footer: {
                    Text("Your favorites, watch later list and history are stored only on this device.")
                }

                Section("About") {
                    HStack { Text("Version"); Spacer(); Text(version).foregroundStyle(.secondary) }
                    Link("Privacy Policy", destination: Config.privacyPolicyURL)
                    Link("Support", destination: Config.supportURL)
                }

                Section {
                } footer: {
                    Text("OnixTube is a web browser for video websites. Videos, ads and accounts are provided by each website. OnixTube is not affiliated with YouTube, Google, Dailymotion, Twitch, Rumble or Vimeo.")
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Clear watch history?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear", role: .destructive) { library.clear(.history) }
            }
        }
    }
}
