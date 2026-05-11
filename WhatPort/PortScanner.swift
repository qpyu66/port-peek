import Foundation

enum PortScanner {
    static func scan() throws -> [PortInfo] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        process.arguments = ["-nP", "-iTCP", "-sTCP:LISTEN"]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let output = String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        if process.terminationStatus != 0, output.isEmpty {
            let error = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if error.isEmpty {
                return []
            }

            throw NSError(domain: "PortScanner", code: Int(process.terminationStatus), userInfo: [
                NSLocalizedDescriptionKey: error
            ])
        }

        return enrich(parse(output))
    }

    static func parse(_ output: String) -> [PortInfo] {
        output
            .split(whereSeparator: \.isNewline)
            .dropFirst()
            .compactMap(parseLine)
            .uniquedByPort()
            .sorted { $0.port < $1.port }
    }

    private static func parseLine(_ line: Substring) -> PortInfo? {
        let columns = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard columns.count >= 9 else {
            return nil
        }

        let command = columns[0]
        guard let pid = Int(columns[1]) else {
            return nil
        }

        let name = columns[8]
        guard let endpoint = extractEndpoint(from: name) else {
            return nil
        }

        return PortInfo(
            port: endpoint.port,
            host: endpoint.host,
            processName: command,
            pid: pid,
            serviceName: inferServiceName(from: command),
            projectName: nil,
            commandLine: nil,
            workingDirectory: nil
        )
    }

    private static func enrich(_ ports: [PortInfo]) -> [PortInfo] {
        ports.map { portInfo in
            let workingDirectory = fetchWorkingDirectory(pid: portInfo.pid)
            let commandLine = fetchCommandLine(pid: portInfo.pid)
            let projectName = inferProjectName(
                serviceName: portInfo.serviceName,
                processName: portInfo.processName,
                commandLine: commandLine,
                workingDirectory: workingDirectory
            )

            return PortInfo(
                port: portInfo.port,
                host: portInfo.host,
                processName: portInfo.processName,
                pid: portInfo.pid,
                serviceName: portInfo.serviceName,
                projectName: projectName,
                commandLine: commandLine,
                workingDirectory: workingDirectory
            )
        }
    }

    private static func fetchWorkingDirectory(pid: Int) -> String? {
        let output = runProcess(path: "/usr/sbin/lsof", arguments: ["-a", "-p", "\(pid)", "-d", "cwd", "-Fn"])
        return output?
            .split(whereSeparator: \.isNewline)
            .first { $0.hasPrefix("n/") }
            .map { String($0.dropFirst()) }
    }

    private static func fetchCommandLine(pid: Int) -> String? {
        runProcess(path: "/bin/ps", arguments: ["-p", "\(pid)", "-o", "command="])?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func runProcess(path: String, arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return nil
        }

        guard process.terminationStatus == 0 else {
            return nil
        }

        return String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
    }

    private static func inferProjectName(
        serviceName: String,
        processName: String,
        commandLine: String?,
        workingDirectory: String?
    ) -> String? {
        if let fromDirectory = projectNameFromWorkingDirectory(workingDirectory) {
            return fromDirectory
        }

        if let fromCommand = projectNameFromCommandLine(commandLine) {
            return fromCommand
        }

        let normalized = processName.lowercased()
        if serviceName != processName, normalized == "node" || normalized.hasPrefix("python") || normalized == "ruby" {
            return nil
        }

        return nil
    }

    private static func projectNameFromWorkingDirectory(_ workingDirectory: String?) -> String? {
        guard let workingDirectory, !workingDirectory.isEmpty else {
            return nil
        }

        let ignored = Set(["/", "/usr", "/usr/bin", "/usr/local", "/usr/local/bin", "/opt/homebrew", "/opt/homebrew/bin"])
        guard !ignored.contains(workingDirectory) else {
            return nil
        }

        let url = URL(fileURLWithPath: workingDirectory)
        let lastComponent = url.lastPathComponent
        guard !lastComponent.isEmpty, lastComponent != "/" else {
            return nil
        }

        return lastComponent
    }

    private static func projectNameFromCommandLine(_ commandLine: String?) -> String? {
        guard let commandLine, !commandLine.isEmpty else {
            return nil
        }

        let pathExtensions = ["js", "mjs", "cjs", "ts", "tsx", "py", "rb", "jar"]
        let tokens = commandLine.split(whereSeparator: \.isWhitespace).map(String.init)
        for token in tokens {
            let cleaned = token.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            let url = URL(fileURLWithPath: cleaned)
            if pathExtensions.contains(url.pathExtension.lowercased()) {
                let name = url.deletingPathExtension().lastPathComponent
                if !name.isEmpty {
                    return name
                }
            }
        }

        return nil
    }

    private static func extractEndpoint(from name: String) -> (host: String, port: Int)? {
        guard let lastColon = name.lastIndex(of: ":") else {
            return nil
        }

        let suffix = name[name.index(after: lastColon)...]
        let digits = suffix.prefix { $0.isNumber }
        guard let port = Int(digits) else {
            return nil
        }

        let rawHost = String(name[..<lastColon])
        let host = rawHost
            .trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return (host.isEmpty ? "localhost" : host, port)
    }

    private static func inferServiceName(from processName: String) -> String {
        let normalized = processName.lowercased()

        if normalized == "node" || normalized.hasPrefix("node-") { return "Node.js" }
        if normalized == "python" || normalized == "python3" || normalized.hasPrefix("python") { return "Python" }
        if normalized == "ruby" { return "Ruby" }
        if normalized == "java" { return "Java" }
        if normalized == "go" { return "Go" }
        if normalized == "docker-proxy" { return "Docker" }
        if normalized == "nginx" { return "Nginx" }
        if normalized == "httpd" || normalized == "apache2" { return "Apache" }
        if normalized == "php" { return "PHP" }
        if normalized == "postgres" { return "PostgreSQL" }
        if normalized == "mysqld" { return "MySQL" }
        if normalized == "redis-server" { return "Redis" }

        return processName
    }
}

private extension Array where Element == PortInfo {
    func uniquedByPort() -> [PortInfo] {
        var seen = Set<Int>()
        return filter { portInfo in
            seen.insert(portInfo.port).inserted
        }
    }
}
