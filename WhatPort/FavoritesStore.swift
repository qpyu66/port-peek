import Foundation

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var entries: [Int: FavoriteEntry] = [:]

    private let defaults: UserDefaults
    private let key = "FavoritePorts"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func entry(for port: Int) -> FavoriteEntry? {
        entries[port]
    }

    func save(entry: FavoriteEntry) {
        entries[entry.port] = entry
        persist()
    }

    func delete(port: Int) {
        entries.removeValue(forKey: port)
        persist()
    }

    func toggleFavorite(port: Int, defaultName: String = "") {
        if let existing = entries[port] {
            if existing.isFavorite {
                delete(port: port)
            } else {
                var updated = existing
                updated.isFavorite = true
                save(entry: updated)
            }
        } else {
            save(entry: FavoriteEntry(port: port, customName: defaultName, memo: "", isFavorite: true))
        }
    }

    private func load() {
        guard let data = defaults.data(forKey: key) else {
            entries = [:]
            return
        }

        do {
            let decoded = try JSONDecoder().decode([Int: FavoriteEntry].self, from: data)
            entries = decoded
        } catch {
            entries = [:]
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(entries)
            defaults.set(data, forKey: key)
        } catch {
            assertionFailure("Failed to persist favorites: \(error)")
        }
    }
}
