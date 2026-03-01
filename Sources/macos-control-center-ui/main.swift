import SwiftUI
import ControlCore

@main
struct MacOSControlCenterUIApp: App {
    var body: some Scene {
        WindowGroup("macOS Control Center") {
            DashboardView()
                .frame(minWidth: 1080, minHeight: 720)
        }
    }
}

private enum SectionTab: String, CaseIterable, Identifiable {
    case apps = "Apps"
    case processes = "Processes"
    case services = "Services"

    var id: String { rawValue }
}

private enum AppsSortField: String, CaseIterable, Identifiable {
    case name = "Name"
    case pid = "PID"
    case bundle = "Bundle"
    case active = "Active"

    var id: String { rawValue }
}

private enum ProcessesSortField: String, CaseIterable, Identifiable {
    case pid = "PID"
    case ppid = "PPID"
    case cpu = "CPU"
    case memory = "Mem"
    case state = "State"
    case command = "Command"

    var id: String { rawValue }
}

private enum ServicesSortField: String, CaseIterable, Identifiable {
    case label = "Label"
    case status = "Status"
    case pid = "PID"

    var id: String { rawValue }
}

@MainActor
private final class DashboardViewModel: ObservableObject {
    @Published var selectedTab: SectionTab = .apps
    @Published var filterText = ""
    @Published var apps: [RunningAppInfo] = []
    @Published var processes: [ProcessEntry] = []
    @Published var services: [ServiceInfo] = []
    @Published var hardwareProfile: HardwareProfile = SystemHardware.current()
    @Published var lastRefreshAt: Date?
    @Published var appsDelta = 0
    @Published var processesDelta = 0
    @Published var servicesDelta = 0
    @Published var appsSortField: AppsSortField = .name
    @Published var appsSortAscending = true
    @Published var processesSortField: ProcessesSortField = .cpu
    @Published var processesSortAscending = false
    @Published var servicesSortField: ServicesSortField = .label
    @Published var servicesSortAscending = true
    @Published var isLoading = false
    @Published var feedbackText = "Sẵn sàng."
    @Published var feedbackIsError = false

    var sortedApps: [RunningAppInfo] {
        apps.sorted { lhs, rhs in
            switch appsSortField {
            case .name:
                return compareStrings(lhs.name, rhs.name, ascending: appsSortAscending, fallback: lhs.pid < rhs.pid)
            case .pid:
                return compare(lhs.pid, rhs.pid, ascending: appsSortAscending)
            case .bundle:
                return compareStrings(lhs.bundleIdentifier, rhs.bundleIdentifier, ascending: appsSortAscending, fallback: lhs.pid < rhs.pid)
            case .active:
                let lv = lhs.isActive ? 1 : 0
                let rv = rhs.isActive ? 1 : 0
                return compare(lv, rv, ascending: appsSortAscending, fallback: lhs.pid < rhs.pid)
            }
        }
    }

    var sortedProcesses: [ProcessEntry] {
        processes.sorted { lhs, rhs in
            switch processesSortField {
            case .pid:
                return compare(lhs.pid, rhs.pid, ascending: processesSortAscending)
            case .ppid:
                return compare(lhs.ppid, rhs.ppid, ascending: processesSortAscending, fallback: lhs.pid < rhs.pid)
            case .cpu:
                return compare(doubleValue(lhs.cpu), doubleValue(rhs.cpu), ascending: processesSortAscending, fallback: lhs.pid < rhs.pid)
            case .memory:
                return compare(doubleValue(lhs.memory), doubleValue(rhs.memory), ascending: processesSortAscending, fallback: lhs.pid < rhs.pid)
            case .state:
                return compareStrings(lhs.state, rhs.state, ascending: processesSortAscending, fallback: lhs.pid < rhs.pid)
            case .command:
                return compareStrings(lhs.command, rhs.command, ascending: processesSortAscending, fallback: lhs.pid < rhs.pid)
            }
        }
    }

    var sortedServices: [ServiceInfo] {
        services.sorted { lhs, rhs in
            switch servicesSortField {
            case .label:
                return compareStrings(lhs.label, rhs.label, ascending: servicesSortAscending)
            case .status:
                return compare(intValue(lhs.status), intValue(rhs.status), ascending: servicesSortAscending, fallback: lhs.label < rhs.label)
            case .pid:
                return compare(intValue(lhs.pid), intValue(rhs.pid), ascending: servicesSortAscending, fallback: lhs.label < rhs.label)
            }
        }
    }

    func refreshCurrentTab() async {
        guard !isLoading else { return }
        isLoading = true
        feedbackText = "Đang tải dữ liệu \(selectedTab.rawValue)..."
        feedbackIsError = false
        defer { isLoading = false }

        do {
            let filter = normalizeFilter(filterText)
            switch selectedTab {
            case .apps:
                let previous = apps.count
                let result = try await runOnBackground { SystemControl.listRunningApps(filter: filter) }
                apps = result
                appsDelta = apps.count - previous
                setSuccess("Đã tải \(apps.count) app.")
            case .processes:
                let previous = processes.count
                let result = try await runOnBackground { try SystemControl.listProcesses(filter: filter) }
                processes = result
                processesDelta = processes.count - previous
                setSuccess("Đã tải \(processes.count) process.")
            case .services:
                let previous = services.count
                let result = try await runOnBackground { try SystemControl.listServices(filter: filter) }
                services = result
                servicesDelta = services.count - previous
                setSuccess("Đã tải \(services.count) service.")
            }
        } catch {
            setError(error)
        }
    }

    func refreshAll() async {
        guard !isLoading else { return }
        isLoading = true
        feedbackText = "Đang tải toàn bộ dữ liệu..."
        feedbackIsError = false
        defer { isLoading = false }

        do {
            let previousApps = apps.count
            let previousProcesses = processes.count
            let previousServices = services.count

            let filter = normalizeFilter(filterText)
            async let appResults = runOnBackground { SystemControl.listRunningApps(filter: filter) }
            async let processResults = runOnBackground { try SystemControl.listProcesses(filter: filter) }
            async let serviceResults = runOnBackground { try SystemControl.listServices(filter: filter) }

            apps = try await appResults
            processes = try await processResults
            services = try await serviceResults

            appsDelta = apps.count - previousApps
            processesDelta = processes.count - previousProcesses
            servicesDelta = services.count - previousServices
            setSuccess("Đã tải Apps (\(apps.count)), Processes (\(processes.count)), Services (\(services.count)).")
        } catch {
            setError(error)
        }
    }

    func quitApp(_ app: RunningAppInfo, force: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        feedbackText = "Đang \(force ? "force quit" : "quit") \(app.name)..."
        feedbackIsError = false
        defer { isLoading = false }

        do {
            let message = try await runOnBackground {
                try SystemControl.quitApp(identifierOrName: app.bundleIdentifier, force: force)
            }
            let filter = normalizeFilter(filterText)
            let previous = apps.count
            let refreshed = try await runOnBackground { SystemControl.listRunningApps(filter: filter) }
            apps = refreshed
            appsDelta = apps.count - previous
            setSuccess(message)
        } catch {
            setError(error)
        }
    }

    func killProcess(_ process: ProcessEntry) async {
        guard !isLoading else { return }
        isLoading = true
        feedbackText = "Đang kill PID \(process.pid)..."
        feedbackIsError = false
        defer { isLoading = false }

        do {
            try await runOnBackground { try SystemControl.killProcess(pid: process.pid) }
            let filter = normalizeFilter(filterText)
            let previous = processes.count
            let refreshed = try await runOnBackground { try SystemControl.listProcesses(filter: filter) }
            processes = refreshed
            processesDelta = processes.count - previous
            setSuccess("Đã gửi SIGTERM tới PID \(process.pid).")
        } catch {
            setError(error)
        }
    }

    func controlService(_ service: ServiceInfo, action: ServiceAction) async {
        guard !isLoading else { return }
        isLoading = true
        feedbackText = "Đang \(action.rawValue) \(service.label)..."
        feedbackIsError = false
        defer { isLoading = false }

        do {
            try await runOnBackground { try SystemControl.controlService(action: action, label: service.label) }
            let filter = normalizeFilter(filterText)
            let previous = services.count
            let refreshed = try await runOnBackground { try SystemControl.listServices(filter: filter) }
            services = refreshed
            servicesDelta = services.count - previous
            setSuccess("Đã \(action.rawValue) service \(service.label).")
        } catch {
            setError(error)
        }
    }

    private func normalizeFilter(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func compare<T: Comparable>(_ lhs: T, _ rhs: T, ascending: Bool, fallback: Bool? = nil) -> Bool {
        if lhs == rhs {
            return fallback ?? false
        }
        return ascending ? lhs < rhs : lhs > rhs
    }

    private func compareStrings(_ lhs: String, _ rhs: String, ascending: Bool, fallback: Bool? = nil) -> Bool {
        let cmp = lhs.localizedCaseInsensitiveCompare(rhs)
        if cmp == .orderedSame {
            return fallback ?? false
        }
        return ascending ? (cmp == .orderedAscending) : (cmp == .orderedDescending)
    }

    private func intValue(_ value: String) -> Int {
        Int(value) ?? -1
    }

    private func doubleValue(_ value: String) -> Double {
        Double(value.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private func setSuccess(_ message: String) {
        feedbackText = message
        feedbackIsError = false
        lastRefreshAt = Date()
    }

    private func setError(_ error: Error) {
        feedbackText = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        feedbackIsError = true
    }

    private func runOnBackground<T: Sendable>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
        try await Task.detached(priority: .userInitiated) { try work() }.value
    }
}

private struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFilterFocused: Bool

    @State private var selectedAppID: RunningAppInfo.ID?
    @State private var selectedProcessID: ProcessEntry.ID?
    @State private var selectedServiceID: ServiceInfo.ID?

    @State private var autoRefreshEnabled = false
    @State private var refreshIntervalSeconds = 5

    @State private var confirmKillProcess: ProcessEntry?
    @State private var confirmForceQuitApp: RunningAppInfo?
    @State private var confirmStopService: ServiceInfo?

    private enum UITheme {
        static let primary = Color(red: 0.23, green: 0.51, blue: 0.96)      // #3B82F6
        static let secondary = Color(red: 0.38, green: 0.65, blue: 0.98)    // #60A5FA
        static let cta = Color(red: 0.98, green: 0.45, blue: 0.09)          // #F97316
        static let background = Color(red: 0.97, green: 0.98, blue: 0.99)   // #F8FAFC
        static let text = Color(red: 0.12, green: 0.16, blue: 0.23)         // #1E293B
        static let border = Color(red: 0.89, green: 0.91, blue: 0.94)       // #E2E8F0
        static let success = Color(red: 0.08, green: 0.55, blue: 0.26)
        static let warning = Color(red: 0.78, green: 0.40, blue: 0.02)
        static let danger = Color(red: 0.84, green: 0.20, blue: 0.20)
    }

    var body: some View {
        VStack(spacing: 12) {
            header
            statsRow
            controls
            content
            footer
        }
        .padding(16)
        .background(UITheme.background)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: viewModel.selectedTab)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: viewModel.isLoading)
        .task {
            await viewModel.refreshAll()
        }
        .task(id: autoRefreshTaskID) {
            guard autoRefreshEnabled else { return }

            while autoRefreshEnabled && !Task.isCancelled {
                let ns = UInt64(refreshIntervalSeconds) * 1_000_000_000
                try? await Task.sleep(nanoseconds: ns)
                guard autoRefreshEnabled, !Task.isCancelled else { break }
                await viewModel.refreshCurrentTab()
            }
        }
        .onChange(of: viewModel.selectedTab) { _ in
            clearSelections()
            Task { await viewModel.refreshCurrentTab() }
        }
        .onAppear {
            isFilterFocused = true
        }
        .alert("Xác nhận kill process", isPresented: killAlertBinding, presenting: confirmKillProcess) { process in
            Button("Cancel", role: .cancel) {
                confirmKillProcess = nil
            }
            Button("Kill", role: .destructive) {
                Task { await viewModel.killProcess(process) }
                confirmKillProcess = nil
            }
        } message: { process in
            Text("Bạn sắp gửi SIGTERM đến PID \(process.pid): \(process.command)")
        }
        .alert("Xác nhận force quit", isPresented: forceQuitAlertBinding, presenting: confirmForceQuitApp) { app in
            Button("Cancel", role: .cancel) {
                confirmForceQuitApp = nil
            }
            Button("Force Quit", role: .destructive) {
                Task { await viewModel.quitApp(app, force: true) }
                confirmForceQuitApp = nil
            }
        } message: { app in
            Text("Force quit có thể làm mất dữ liệu chưa lưu của \(app.name).")
        }
        .alert("Xác nhận stop service", isPresented: stopServiceAlertBinding, presenting: confirmStopService) { service in
            Button("Cancel", role: .cancel) {
                confirmStopService = nil
            }
            Button("Stop", role: .destructive) {
                Task { await viewModel.controlService(service, action: .stop) }
                confirmStopService = nil
            }
        } message: { service in
            Text("Bạn sắp dừng service: \(service.label)")
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("macOS Control Center")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(UITheme.text)

                Text("Màn hình vận hành app/process/service theo thời gian thực")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: viewModel.hardwareProfile.isAppleSilicon ? "cpu.fill" : "cpu")
                Text(viewModel.hardwareProfile.summary)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(viewModel.hardwareProfile.isAppleSilicon ? UITheme.success.opacity(0.15) : UITheme.warning.opacity(0.18))
            .clipShape(Capsule())
        }
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            StatCard(title: "Apps", value: "\(viewModel.apps.count)", delta: viewModel.appsDelta, tint: UITheme.success)
            StatCard(title: "Processes", value: "\(viewModel.processes.count)", delta: viewModel.processesDelta, tint: UITheme.primary)
            StatCard(title: "Services", value: "\(viewModel.services.count)", delta: viewModel.servicesDelta, tint: UITheme.secondary)
            StatCard(title: "Current Tab", value: "\(currentTabCount)", tint: UITheme.cta)

            VStack(alignment: .trailing, spacing: 2) {
                Text("Last refresh")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(lastRefreshText)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, 10)
        }
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Picker("Section", selection: $viewModel.selectedTab) {
                ForEach(SectionTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 340)

            TextField("Lọc theo từ khóa", text: $viewModel.filterText)
                .textFieldStyle(.roundedBorder)
                .focused($isFilterFocused)
                .onSubmit {
                    Task { await viewModel.refreshCurrentTab() }
                }
                .accessibilityLabel("Bộ lọc dữ liệu")
                .accessibilityHint("Nhập từ khóa để lọc app, process hoặc service")

            Button("Clear") {
                viewModel.filterText = ""
                isFilterFocused = true
                Task { await viewModel.refreshCurrentTab() }
            }
            .buttonStyle(.bordered)
            .keyboardShortcut(.delete, modifiers: [.command])

            Toggle("Auto", isOn: $autoRefreshEnabled)
                .toggleStyle(.switch)

            Stepper(value: $refreshIntervalSeconds, in: 2...30) {
                Text("\(refreshIntervalSeconds)s")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
            }
            .frame(width: 95)
            .disabled(!autoRefreshEnabled)

            sortControls

            Button("Refresh Tab") {
                Task { await viewModel.refreshCurrentTab() }
            }
            .buttonStyle(.borderedProminent)
            .tint(UITheme.primary)
            .keyboardShortcut("r", modifiers: [.command])
            .accessibilityHint("Tải lại dữ liệu tab hiện tại")

            Button("Refresh All") {
                Task { await viewModel.refreshAll() }
            }
            .buttonStyle(.bordered)
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .accessibilityHint("Tải lại toàn bộ apps, processes và services")
        }
    }

    private var content: some View {
        HSplitView {
            tablePanel
                .frame(minWidth: 760)
            inspectorPanel
                .frame(minWidth: 260, maxWidth: 360)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .center) {
            if viewModel.isLoading {
                loadingOverlay
            }
        }
    }

    @ViewBuilder
    private var tablePanel: some View {
        switch viewModel.selectedTab {
        case .apps:
            tableContainer(isEmpty: viewModel.sortedApps.isEmpty, emptyTitle: "Không có app phù hợp với bộ lọc.") {
                Table(viewModel.sortedApps, selection: $selectedAppID) {
                TableColumn("PID") { app in
                    Text("\(app.pid)")
                }
                .width(min: 80, ideal: 90)

                TableColumn("Name") { app in
                    Text(app.name)
                }

                TableColumn("Bundle ID") { app in
                    Text(app.bundleIdentifier)
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                }

                TableColumn("Active") { app in
                    Label(app.isActive ? "Yes" : "No", systemImage: app.isActive ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(app.isActive ? UITheme.success : .secondary)
                }
                .width(min: 80, ideal: 90)
            }
            }
        case .processes:
            tableContainer(isEmpty: viewModel.sortedProcesses.isEmpty, emptyTitle: "Không có process phù hợp với bộ lọc.") {
                Table(viewModel.sortedProcesses, selection: $selectedProcessID) {
                TableColumn("PID") { process in
                    Text("\(process.pid)")
                }
                .width(min: 80, ideal: 90)

                TableColumn("PPID") { process in
                    Text("\(process.ppid)")
                }
                .width(min: 80, ideal: 90)

                TableColumn("State") { process in
                    Text(process.state)
                }
                .width(min: 70, ideal: 80)

                TableColumn("CPU") { process in
                    Text(process.cpu)
                }
                .width(min: 70, ideal: 80)

                TableColumn("Mem") { process in
                    Text(process.memory)
                }
                .width(min: 70, ideal: 80)

                TableColumn("Command") { process in
                    Text(process.command)
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                }
            }
            }
        case .services:
            tableContainer(isEmpty: viewModel.sortedServices.isEmpty, emptyTitle: "Không có service phù hợp với bộ lọc.") {
                Table(viewModel.sortedServices, selection: $selectedServiceID) {
                TableColumn("PID") { service in
                    Text(service.pid)
                }
                .width(min: 90, ideal: 100)

                TableColumn("Status") { service in
                    Label(service.status, systemImage: service.status == "0" ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .foregroundStyle(service.status == "0" ? UITheme.success : UITheme.warning)
                }
                .width(min: 80, ideal: 90)

                TableColumn("Label") { service in
                    Text(service.label)
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                }
            }
            }
        }
    }

    @ViewBuilder
    private var sortControls: some View {
        switch viewModel.selectedTab {
        case .apps:
            Picker("Sort", selection: $viewModel.appsSortField) {
                ForEach(AppsSortField.allCases) { field in
                    Text(field.rawValue).tag(field)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 120)

            sortOrderButton(isAscending: viewModel.appsSortAscending) {
                viewModel.appsSortAscending.toggle()
            }
        case .processes:
            Picker("Sort", selection: $viewModel.processesSortField) {
                ForEach(ProcessesSortField.allCases) { field in
                    Text(field.rawValue).tag(field)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 130)

            sortOrderButton(isAscending: viewModel.processesSortAscending) {
                viewModel.processesSortAscending.toggle()
            }
        case .services:
            Picker("Sort", selection: $viewModel.servicesSortField) {
                ForEach(ServicesSortField.allCases) { field in
                    Text(field.rawValue).tag(field)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 120)

            sortOrderButton(isAscending: viewModel.servicesSortAscending) {
                viewModel.servicesSortAscending.toggle()
            }
        }
    }

    private func sortOrderButton(isAscending: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            Label(isAscending ? "Asc" : "Desc", systemImage: isAscending ? "arrow.up" : "arrow.down")
                .font(.system(size: 12, weight: .semibold))
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Đảo chiều sort")
    }

    private var inspectorPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Inspector")
                .font(.system(size: 14, weight: .bold))

            Divider()

            switch viewModel.selectedTab {
            case .apps:
                appInspector
            case .processes:
                processInspector
            case .services:
                serviceInspector
            }

            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(UITheme.border, lineWidth: 1)
                )
        )
    }

    @ViewBuilder
    private var appInspector: some View {
        if let app = selectedApp {
            InfoLine(label: "Name", value: app.name)
            InfoLine(label: "PID", value: "\(app.pid)")
            InfoLine(label: "Bundle", value: app.bundleIdentifier)
            InfoLine(label: "Active", value: app.isActive ? "Yes" : "No")

            Divider()

            Button("Quit App") {
                Task { await viewModel.quitApp(app, force: false) }
            }
            .buttonStyle(.borderedProminent)
            .tint(UITheme.primary)
            .disabled(viewModel.isLoading)

            Button("Force Quit") {
                confirmForceQuitApp = app
            }
            .buttonStyle(.bordered)
            .tint(UITheme.danger)
            .disabled(viewModel.isLoading)
            .keyboardShortcut("k", modifiers: [.command, .option])
        } else {
            inspectorHint("Chọn một app để thao tác.")
        }
    }

    @ViewBuilder
    private var processInspector: some View {
        if let process = selectedProcess {
            InfoLine(label: "PID", value: "\(process.pid)")
            InfoLine(label: "PPID", value: "\(process.ppid)")
            InfoLine(label: "State", value: process.state)
            InfoLine(label: "CPU", value: process.cpu)
            InfoLine(label: "Mem", value: process.memory)
            InfoLine(label: "Command", value: process.command)

            Divider()

            Button("Kill Process") {
                confirmKillProcess = process
            }
            .buttonStyle(.borderedProminent)
            .tint(UITheme.danger)
            .disabled(viewModel.isLoading)
            .keyboardShortcut(.delete, modifiers: [.command, .option])
        } else {
            inspectorHint("Chọn một process để thao tác.")
        }
    }

    @ViewBuilder
    private var serviceInspector: some View {
        if let service = selectedService {
            InfoLine(label: "Label", value: service.label)
            InfoLine(label: "PID", value: service.pid)
            InfoLine(label: "Status", value: service.status)

            Divider()

            Button("Start") {
                Task { await viewModel.controlService(service, action: .start) }
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.isLoading)

            Button("Stop") {
                confirmStopService = service
            }
            .buttonStyle(.bordered)
            .tint(UITheme.danger)
            .disabled(viewModel.isLoading)

            Button("Restart") {
                Task { await viewModel.controlService(service, action: .restart) }
            }
            .buttonStyle(.borderedProminent)
            .tint(UITheme.cta)
            .disabled(viewModel.isLoading)
            .keyboardShortcut("e", modifiers: [.command, .option])
        } else {
            inspectorHint("Chọn một service để thao tác.")
        }
    }

    private func inspectorHint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.top, 8)
    }

    private var footer: some View {
        HStack {
            Label(
                viewModel.feedbackText,
                systemImage: viewModel.feedbackIsError ? "xmark.circle.fill" : "checkmark.circle.fill"
            )
            .foregroundStyle(viewModel.feedbackIsError ? UITheme.danger : UITheme.success)

            Spacer()

            if viewModel.isLoading {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .font(.system(size: 12, weight: .medium))
    }

    private var selectedApp: RunningAppInfo? {
        guard let id = selectedAppID else { return nil }
        return viewModel.apps.first(where: { $0.id == id })
    }

    private var selectedProcess: ProcessEntry? {
        guard let id = selectedProcessID else { return nil }
        return viewModel.processes.first(where: { $0.id == id })
    }

    private var selectedService: ServiceInfo? {
        guard let id = selectedServiceID else { return nil }
        return viewModel.services.first(where: { $0.id == id })
    }

    private var currentTabCount: Int {
        switch viewModel.selectedTab {
        case .apps:
            return viewModel.apps.count
        case .processes:
            return viewModel.processes.count
        case .services:
            return viewModel.services.count
        }
    }

    private var lastRefreshText: String {
        guard let date = viewModel.lastRefreshAt else { return "--:--:--" }
        return date.formatted(date: .omitted, time: .standard)
    }

    private var autoRefreshTaskID: String {
        "\(autoRefreshEnabled)-\(refreshIntervalSeconds)-\(viewModel.selectedTab.rawValue)"
    }

    private var loadingOverlay: some View {
        VStack(spacing: 8) {
            ProgressView()
                .controlSize(.regular)
            Text("Đang tải dữ liệu...")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func tableContainer<Content: View>(isEmpty: Bool, emptyTitle: String, @ViewBuilder content: () -> Content) -> some View {
        ZStack {
            content()
            if isEmpty && !viewModel.isLoading {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 24))
                        .foregroundStyle(.secondary)
                    Text(emptyTitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var killAlertBinding: Binding<Bool> {
        Binding(
            get: { confirmKillProcess != nil },
            set: { show in if !show { confirmKillProcess = nil } }
        )
    }

    private var forceQuitAlertBinding: Binding<Bool> {
        Binding(
            get: { confirmForceQuitApp != nil },
            set: { show in if !show { confirmForceQuitApp = nil } }
        )
    }

    private var stopServiceAlertBinding: Binding<Bool> {
        Binding(
            get: { confirmStopService != nil },
            set: { show in if !show { confirmStopService = nil } }
        )
    }

    private func clearSelections() {
        selectedAppID = nil
        selectedProcessID = nil
        selectedServiceID = nil
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    var delta: Int? = nil
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                if let delta {
                    Label(deltaDescription(delta), systemImage: deltaIcon(delta))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(deltaColor(delta))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(tint.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func deltaIcon(_ delta: Int) -> String {
        if delta > 0 { return "arrow.up.right" }
        if delta < 0 { return "arrow.down.right" }
        return "minus"
    }

    private func deltaDescription(_ delta: Int) -> String {
        if delta > 0 { return "+\(delta)" }
        return "\(delta)"
    }

    private func deltaColor(_ delta: Int) -> Color {
        if delta > 0 { return Color.green }
        if delta < 0 { return Color.red }
        return Color.secondary
    }
}

private struct InfoLine: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
    }
}
