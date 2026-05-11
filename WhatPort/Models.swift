import Foundation

struct PortInfo: Identifiable, Hashable {
    var id: String { "\(port)-\(pid)-\(processName)" }

    let port: Int
    let host: String
    let processName: String
    let pid: Int
    var serviceName: String
    var projectName: String?
    var commandLine: String?
    var workingDirectory: String?

    var browserHost: String {
        switch host {
        case "*", "0.0.0.0", "::":
            return "localhost"
        case "::1":
            return "[::1]"
        default:
            return host
        }
    }

    var browserURL: URL? {
        URL(string: "http://\(browserHost):\(port)")
    }
}

struct FavoriteEntry: Codable, Identifiable, Hashable {
    let port: Int
    var customName: String
    var memo: String
    var isFavorite: Bool

    var id: Int { port }
}

struct PortRowData: Identifiable, Hashable {
    let port: Int
    let portInfo: PortInfo?
    let lastKnownPortInfo: PortInfo?
    let favorite: FavoriteEntry?

    var id: Int { port }

    var isActive: Bool { portInfo != nil }
    var isFavorite: Bool { favorite?.isFavorite == true }
    var displayPortInfo: PortInfo? { portInfo ?? lastKnownPortInfo }

    var displayName: String {
        if let name = favorite?.customName.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            return name
        }

        if let projectName = displayPortInfo?.projectName?.trimmingCharacters(in: .whitespacesAndNewlines), !projectName.isEmpty {
            return projectName
        }

        return displayPortInfo?.serviceName ?? "포트 \(port)"
    }

    var processLabel: String {
        guard let portInfo = displayPortInfo else {
            return "실행 중 아님"
        }

        let state = isActive ? "실행 중" : "마지막 감지"
        if let projectName = portInfo.projectName?.trimmingCharacters(in: .whitespacesAndNewlines), !projectName.isEmpty {
            return "\(state) · \(portInfo.serviceName) · \(portInfo.processName) · PID \(portInfo.pid)"
        }

        return "\(state) · \(portInfo.processName) · PID \(portInfo.pid)"
    }

    var addressLabel: String {
        guard let portInfo = displayPortInfo else {
            return ""
        }

        return "\(portInfo.host):\(port)"
    }

    var pathLabel: String {
        guard let workingDirectory = displayPortInfo?.workingDirectory?.trimmingCharacters(in: .whitespacesAndNewlines), !workingDirectory.isEmpty else {
            return ""
        }

        return workingDirectory
    }

    var memo: String {
        favorite?.memo.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
