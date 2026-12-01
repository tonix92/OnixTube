import SwiftUI

/// Lista e të preferuarave, "Shiko më vonë" ose historikut.
struct SavedListView: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var browser: BrowserController
    let kind: Library.Kind
    @State private var confirmClear = false

    private var title: LocalizedStringKey {
        switch kind {
        case .favorites: return "Favorites"
        case .watchLater: return "Watch Later"
        case .history: return "History"
        }
    }

    var body: some View {
        let items = library.items(kind)
        Group {
            if items.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("Nothing here yet")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(items) { page in
                        Button { browser.open(page.url) } label: { PageRow(page: page) }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.black)
                    }
                    .onDelete { library.remove(at: $0, from: kind) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !items.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear", role: .destructive) { confirmClear = true }
                }
            }
        }
        .confirmationDialog("Clear all?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { library.clear(kind) }
        }
    }
}

struct PageRow: View {
    let page: SavedPage

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let thumb = page.thumbnail {
                    AsyncImage(url: thumb) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.white.opacity(0.08)
                    }
                } else {
                    ZStack {
                        Color.white.opacity(0.08)
                        Image(systemName: "globe").foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 112, height: 63)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(page.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white)
                    .lineLimit(2)
                Text(page.host)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}
