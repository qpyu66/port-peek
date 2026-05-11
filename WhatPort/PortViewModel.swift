import AppKit
import Combine
import Foundation

@MainActor
final class PortViewModel: ObservableObject {
    @Published private(set) var mergedRows: [PortRowData] = []
    @Published private(set) var activePorts: [PortInfo] = []
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshedAt: Date?
    @Published var lastError: String?
    @Published var showInactivePorts = false {
        didSet {
            rebuildRows()
        }
    }

    let favoritesStore: FavoritesStore
    private var knownPorts: [Int: PortInfo] = [:]

    init(favoritesStore: FavoritesStore = FavoritesStore()) {
        self.favoritesStore = favoritesStore
        rebuildRows()
        refresh()
    }

    var favoriteRows: [PortRowData] {
        mergedRows.filter(\.isFavorite)
    }

    var regularRows: [PortRowData] {
        mergedRows.filter { !$0.isFavorite }
    }

    func refresh() {
        guard !isRefreshing else {
            return
        }

        isRefreshing = true
        Task.detached(priority: .utility) {
            do {
                let ports = try PortScanner.scan()
                await MainActor.run {
                    self.activePorts = ports
                    for port in ports {
                        self.knownPorts[port.port] = port
                    }
                    self.lastRefreshedAt = Date()
                    self.lastError = nil
                    self.isRefreshing = false
                    self.rebuildRows()
                }
            } catch {
                await MainActor.run {
                    self.lastError = error.localizedDescription
                    self.isRefreshing = false
                    self.rebuildRows()
                }
            }
        }
    }

    func toggleFavorite(for row: PortRowData) {
        favoritesStore.toggleFavorite(port: row.port, defaultName: row.portInfo?.serviceName ?? "")
        rebuildRows()
    }

    func saveFavorite(port: Int, customName: String, memo: String) {
        favoritesStore.save(entry: FavoriteEntry(port: port, customName: customName, memo: memo, isFavorite: true))
        rebuildRows()
    }

    func removeFavorite(port: Int) {
        favoritesStore.delete(port: port)
        rebuildRows()
    }

    func openInBrowser(row: PortRowData) {
        guard let url = row.portInfo?.browserURL ?? URL(string: "http://localhost:\(row.port)") else {
            return
        }

        NSWorkspace.shared.open(url)
    }

    func openInBrowser(port: Int, host: String) {
        let browserHost = host == "::1" ? "[::1]" : host
        guard let url = URL(string: "http://\(browserHost):\(port)") else {
            return
        }

        NSWorkspace.shared.open(url)
    }

    private func rebuildRows() {
        let activeByPort = Dictionary(uniqueKeysWithValues: activePorts.map { ($0.port, $0) })
        let activePorts = Set(activeByPort.keys)
        let rememberedPorts = Set(knownPorts.keys).union(favoritesStore.entries.keys)
        let allPorts = showInactivePorts ? activePorts.union(rememberedPorts) : activePorts

        mergedRows = allPorts.map { port in
            PortRowData(
                port: port,
                portInfo: activeByPort[port],
                lastKnownPortInfo: knownPorts[port],
                favorite: favoritesStore.entry(for: port)
            )
        }
        .sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite {
                return lhs.isFavorite && !rhs.isFavorite
            }

            if lhs.isActive != rhs.isActive {
                return lhs.isActive && !rhs.isActive
            }

            return lhs.port < rhs.port
        }
    }
}
