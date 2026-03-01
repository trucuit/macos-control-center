import Foundation
import ControlCore

@main
struct MacOSControlCenterCLI {
    static func main() {
        let hardware = SystemHardware.current()
        if !hardware.isAppleSilicon {
            fputs("Warning: Bản này được tối ưu chủ yếu cho Apple Silicon (arm64). Máy hiện tại: \(hardware.machine)\n", stderr)
        }

        let router = CLIRouter(arguments: Array(CommandLine.arguments.dropFirst()))
        router.run()
    }
}

private struct CLIRouter {
    let arguments: [String]

    func run() {
        do {
            guard let command = arguments.first else {
                printUsage()
                return
            }

            switch command {
            case "help", "-h", "--help":
                printUsage()
            case "list":
                try handleList(Array(arguments.dropFirst()))
            case "kill":
                try handleKill(Array(arguments.dropFirst()))
            case "quit-app":
                try handleQuitApp(Array(arguments.dropFirst()))
            case "service":
                try handleService(Array(arguments.dropFirst()))
            default:
                throw CLIError.unknownCommand(command)
            }
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            fputs("Error: \(message)\n", stderr)
            printUsage()
            exit(1)
        }
    }

    private func handleList(_ args: [String]) throws {
        guard let target = args.first else {
            throw CLIError.missingArgument("Bạn cần chọn: apps | processes | services")
        }
        let filter = args.count > 1 ? args[1] : nil

        switch target {
        case "apps":
            let apps = SystemControl.listRunningApps(filter: filter)
            print("Running apps: \(apps.count)")
            print("\("PID".padded(to: 7)) \("NAME".padded(to: 35)) \("BUNDLE ID".padded(to: 35)) ACTIVE")
            for app in apps {
                print(
                    "\(String(app.pid).padded(to: 7)) \(app.name.padded(to: 35)) \(app.bundleIdentifier.padded(to: 35)) \(app.isActive ? "yes" : "no")"
                )
            }
        case "processes":
            let processes = try SystemControl.listProcesses(filter: filter)
            print("Processes: \(processes.count)")
            print("\("PID".padded(to: 7)) \("PPID".padded(to: 7)) \("STATE".padded(to: 6)) \("CPU".padded(to: 7)) \("MEM".padded(to: 7)) COMMAND")
            for process in processes {
                print(
                    "\(String(process.pid).padded(to: 7)) \(String(process.ppid).padded(to: 7)) \(process.state.padded(to: 6)) \(process.cpu.padded(to: 7)) \(process.memory.padded(to: 7)) \(process.command)"
                )
            }
        case "services":
            let services = try SystemControl.listServices(filter: filter)
            print("Services (launchctl): \(services.count)")
            print("\("PID".padded(to: 10)) \("STATUS".padded(to: 8)) LABEL")
            for service in services {
                print("\(service.pid.padded(to: 10)) \(service.status.padded(to: 8)) \(service.label)")
            }
        default:
            throw CLIError.invalidSubcommand("list \(target)")
        }
    }

    private func handleKill(_ args: [String]) throws {
        guard let pidRaw = args.first else {
            throw CLIError.missingArgument("kill cần PID. Ví dụ: kill 1234")
        }
        guard let pid = Int32(pidRaw) else {
            throw SystemControlError.invalidPID(pidRaw)
        }
        try SystemControl.killProcess(pid: pid)
        print("Đã gửi SIGTERM tới PID \(pid).")
    }

    private func handleQuitApp(_ args: [String]) throws {
        guard !args.isEmpty else {
            throw CLIError.missingArgument("quit-app cần bundle id hoặc app name")
        }

        let force = args.contains("--force")
        let targetParts = args.filter { $0 != "--force" }
        guard let target = targetParts.first else {
            throw CLIError.missingArgument("Thiếu bundle id hoặc app name")
        }

        let result = try SystemControl.quitApp(identifierOrName: target, force: force)
        print(result)
    }

    private func handleService(_ args: [String]) throws {
        guard args.count >= 2 else {
            throw CLIError.missingArgument("service cần action + label. Ví dụ: service stop com.apple.example")
        }

        let actionRaw = args[0]
        let label = args[1]

        guard let action = ServiceAction(rawValue: actionRaw) else {
            throw CLIError.invalidSubcommand("service \(actionRaw)")
        }

        try SystemControl.controlService(action: action, label: label)
        print("Đã \(action.rawValue) service \(label).")
    }

    private func printUsage() {
        let usage = """
        macos-control-center

        Usage:
          macos-control-center help
          macos-control-center list apps [filter]
          macos-control-center list processes [filter]
          macos-control-center list services [filter]
          macos-control-center kill <pid>
          macos-control-center quit-app <bundle-id-or-name> [--force]
          macos-control-center service start <launchctl-label>
          macos-control-center service stop <launchctl-label>
          macos-control-center service restart <launchctl-label>

        Notes:
          - service start/stop chỉ tác động launch agent/service mà user hiện tại có quyền.
          - Một số app/service hệ thống có thể cần quyền admin hoặc sẽ tự chạy lại.
          - UI app: swift run macos-control-center-ui
        """
        print(usage)
    }
}

private enum CLIError: Error, LocalizedError {
    case unknownCommand(String)
    case invalidSubcommand(String)
    case missingArgument(String)

    var errorDescription: String? {
        switch self {
        case .unknownCommand(let value):
            return "Lệnh không tồn tại: \(value)"
        case .invalidSubcommand(let value):
            return "Subcommand không hợp lệ: \(value)"
        case .missingArgument(let value):
            return value
        }
    }
}

private extension String {
    func padded(to width: Int) -> String {
        if count >= width {
            return String(prefix(width))
        }
        return self + String(repeating: " ", count: width - count)
    }
}
