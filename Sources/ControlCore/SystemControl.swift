import Foundation
import Darwin

#if canImport(AppKit)
import AppKit
#endif

public struct RunningAppInfo: Identifiable, Sendable {
    public var id: Int32 { pid }
    public let name: String
    public let bundleIdentifier: String
    public let pid: Int32
    public let isActive: Bool

    public init(name: String, bundleIdentifier: String, pid: Int32, isActive: Bool) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.pid = pid
        self.isActive = isActive
    }
}

public struct ProcessEntry: Identifiable, Sendable {
    public var id: Int32 { pid }
    public let pid: Int32
    public let ppid: Int32
    public let state: String
    public let cpu: String
    public let memory: String
    public let command: String

    public init(pid: Int32, ppid: Int32, state: String, cpu: String, memory: String, command: String) {
        self.pid = pid
        self.ppid = ppid
        self.state = state
        self.cpu = cpu
        self.memory = memory
        self.command = command
    }
}

public struct ServiceInfo: Identifiable, Sendable {
    public var id: String { label }
    public let pid: String
    public let status: String
    public let label: String

    public init(pid: String, status: String, label: String) {
        self.pid = pid
        self.status = status
        self.label = label
    }
}

public enum ServiceAction: String, Sendable {
    case start
    case stop
    case restart
}

public enum SystemControlError: Error, LocalizedError {
    case appNotFound(String)
    case invalidPID(String)
    case commandFailed(String)
    case parseFailed(String)
    case unsupportedPlatform(String)

    public var errorDescription: String? {
        switch self {
        case .appNotFound(let target):
            return "Không tìm thấy app đang chạy: \(target)"
        case .invalidPID(let pid):
            return "PID không hợp lệ: \(pid)"
        case .commandFailed(let message):
            return message
        case .parseFailed(let line):
            return "Không parse được dữ liệu: \(line)"
        case .unsupportedPlatform(let message):
            return message
        }
    }
}

public enum SystemControl {
    #if canImport(AppKit)
    public static func listRunningApps(filter: String? = nil) -> [RunningAppInfo] {
        let keyword = normalizedFilter(filter)
        let apps = NSWorkspace.shared.runningApplications.compactMap { app -> RunningAppInfo? in
            guard app.activationPolicy != .prohibited else {
                return nil
            }

            return RunningAppInfo(
                name: app.localizedName ?? "(unknown)",
                bundleIdentifier: app.bundleIdentifier ?? "(none)",
                pid: app.processIdentifier,
                isActive: app.isActive
            )
        }

        return apps
            .filter { app in
                guard let keyword else { return true }
                return app.name.localizedCaseInsensitiveContains(keyword)
                    || app.bundleIdentifier.localizedCaseInsensitiveContains(keyword)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    @discardableResult
    public static func quitApp(identifierOrName: String, force: Bool = false) throws -> String {
        let target = NSWorkspace.shared.runningApplications.first {
            ($0.bundleIdentifier ?? "").caseInsensitiveCompare(identifierOrName) == .orderedSame
                || ($0.localizedName ?? "").caseInsensitiveCompare(identifierOrName) == .orderedSame
        }

        guard let app = target else {
            throw SystemControlError.appNotFound(identifierOrName)
        }

        let success = force ? app.forceTerminate() : app.terminate()
        guard success else {
            throw SystemControlError.commandFailed("Không thể yêu cầu app thoát: \(identifierOrName)")
        }

        return "Đã gửi \(force ? "force quit" : "quit") tới \(app.localizedName ?? identifierOrName) (PID \(app.processIdentifier))."
    }
    #else
    public static func listRunningApps(filter: String? = nil) -> [RunningAppInfo] {
        _ = filter
        return []
    }

    @discardableResult
    public static func quitApp(identifierOrName: String, force: Bool = false) throws -> String {
        _ = identifierOrName
        _ = force
        throw SystemControlError.unsupportedPlatform("Lệnh này chỉ hỗ trợ macOS/AppKit.")
    }
    #endif

    public static func listProcesses(filter: String? = nil) throws -> [ProcessEntry] {
        let keyword = normalizedFilter(filter)
        let output = try runCommand("/bin/ps", ["-axo", "pid,ppid,state,%cpu,%mem,command"])
        return output
            .split(separator: "\n")
            .dropFirst()
            .compactMap { parseProcessLine(String($0)) }
            .filter { process in
                guard let keyword else { return true }
                return process.command.localizedCaseInsensitiveContains(keyword)
                    || String(process.pid).localizedCaseInsensitiveContains(keyword)
            }
    }

    public static func listServices(filter: String? = nil) throws -> [ServiceInfo] {
        let keyword = normalizedFilter(filter)
        let output = try runCommand("/bin/launchctl", ["list"])
        return output
            .split(separator: "\n")
            .dropFirst()
            .compactMap { parseServiceLine(String($0)) }
            .filter { service in
                guard let keyword else { return true }
                return service.label.localizedCaseInsensitiveContains(keyword)
                    || service.status.localizedCaseInsensitiveContains(keyword)
                    || service.pid.localizedCaseInsensitiveContains(keyword)
            }
    }

    public static func killProcess(pid: Int32) throws {
        guard Darwin.kill(pid, SIGTERM) == 0 else {
            throw SystemControlError.commandFailed("Kill PID \(pid) thất bại: \(String(cString: strerror(errno)))")
        }
    }

    public static func controlService(action: ServiceAction, label: String) throws {
        switch action {
        case .start:
            _ = try runCommand("/bin/launchctl", ["start", label])
        case .stop:
            _ = try runCommand("/bin/launchctl", ["stop", label])
        case .restart:
            _ = try runCommand("/bin/launchctl", ["stop", label])
            _ = try runCommand("/bin/launchctl", ["start", label])
        }
    }

    private static func runCommand(_ launchPath: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = outputPipe

        try process.run()
        outputPipe.fileHandleForWriting.closeFile()
        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let output = String(data: outputData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if process.terminationStatus != 0 {
            throw SystemControlError.commandFailed("\(launchPath) \(arguments.joined(separator: " ")) lỗi: \(output)")
        }

        return output
    }

    private static func parseProcessLine(_ rawLine: String) -> ProcessEntry? {
        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return nil }

        let parts = line.split(
            maxSplits: 5,
            omittingEmptySubsequences: true,
            whereSeparator: { $0.isWhitespace }
        )
        guard parts.count == 6,
              let pid = Int32(parts[0]),
              let ppid = Int32(parts[1]) else {
            return nil
        }

        return ProcessEntry(
            pid: pid,
            ppid: ppid,
            state: String(parts[2]),
            cpu: String(parts[3]),
            memory: String(parts[4]),
            command: String(parts[5])
        )
    }

    private static func parseServiceLine(_ rawLine: String) -> ServiceInfo? {
        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return nil }

        if line.contains("\t") {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            guard parts.count >= 3 else { return nil }

            return ServiceInfo(pid: parts[0], status: parts[1], label: parts[2])
        }

        let parts = line.split(
            maxSplits: 2,
            omittingEmptySubsequences: true,
            whereSeparator: { $0.isWhitespace }
        )
        guard parts.count == 3 else { return nil }

        return ServiceInfo(
            pid: String(parts[0]),
            status: String(parts[1]),
            label: String(parts[2])
        )
    }

    private static func normalizedFilter(_ filter: String?) -> String? {
        guard let value = filter?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else {
            return nil
        }
        return value
    }
}
