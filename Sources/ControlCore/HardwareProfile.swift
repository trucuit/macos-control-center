import Foundation

public struct HardwareProfile: Sendable {
    public let machine: String
    public let logicalCores: Int
    public let activeCores: Int
    public let physicalMemoryBytes: UInt64

    public var isAppleSilicon: Bool {
        machine == "arm64" || machine == "arm64e"
    }

    public var memoryGB: Double {
        Double(physicalMemoryBytes) / 1_073_741_824.0
    }

    public var summary: String {
        "\(machine) • active cores \(activeCores)/\(logicalCores) • RAM \(String(format: "%.1f", memoryGB)) GB"
    }
}

public enum SystemHardware {
    public static func current() -> HardwareProfile {
        HardwareProfile(
            machine: machineIdentifier(),
            logicalCores: ProcessInfo.processInfo.processorCount,
            activeCores: ProcessInfo.processInfo.activeProcessorCount,
            physicalMemoryBytes: ProcessInfo.processInfo.physicalMemory
        )
    }

    private static func machineIdentifier() -> String {
        var system = utsname()
        uname(&system)
        let capacity = MemoryLayout.size(ofValue: system.machine)
        return withUnsafePointer(to: &system.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: capacity) {
                String(cString: $0)
            }
        }
    }
}
