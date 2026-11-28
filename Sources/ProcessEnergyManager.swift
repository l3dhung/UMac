import Foundation
import Combine
import AppKit

// MARK: - Process Energy & Thermal Monitor

public struct HeavyProcess: Identifiable, Equatable {
    public var id: Int32 { pid }
    public let pid: Int32
    public let name: String
    public let cpu: Double
    public var isFrozen: Bool

    public static func == (lhs: HeavyProcess, rhs: HeavyProcess) -> Bool {
        lhs.pid == rhs.pid && lhs.cpu == rhs.cpu && lhs.isFrozen == rhs.isFrozen
    }
}

@MainActor
public class ProcessEnergyManager: ObservableObject {
    public static let shared = ProcessEnergyManager()

    @Published public var processes: [HeavyProcess] = []
    @Published public var frozenPIDs: Set<Int32> = []
    @Published public var isScanning: Bool = false
    @Published public var lastRefreshed: Date = Date()


    private let ignoredNames: Set<String> = [
        "kernel_task", "launchd", "WindowServer", "sysmond", "UMac",
        "Activity Monitor", "coreaudiod", "loginwindow", "fseventsd",
        "distnoted", "powerd", "opendirectoryd", "trustd", "UserEventAgent",
        "sandboxd", "diskarbitrationd", "mds", "mds_stores", "mdworker",
        "notifyd", "cfprefsd", "logd", "symptomsd", "containermanagerd",
        "Finder", "Dock", "SystemUIServer", "ControlCenter", "NotificationCenter", "Spotlight"
    ]

    /// Tiến trình đang bị UMac tạm dừng/hạ ưu tiên, lưu ra đĩa: nếu UMac bị Force Quit hoặc crash
    /// trước khi tự mở lại, lần chạy sau sẽ mở lại — không để app khác đứng vĩnh viễn.
    private static let pausedKey = "energy_paused_processes"

    private init() {
        refreshProcesses()
    }

    public func refreshProcesses() {
        guard !isScanning else { return }
        isScanning = true

        let currentFrozen = self.frozenPIDs
        let ignored = self.ignoredNames

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }

            let pipe = Pipe()
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/bin/ps")
            task.arguments = ["-Aceo", "%cpu,pid,comm", "-r"]
            task.standardOutput = pipe

            do {
                try task.run()
                task.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let text = String(data: data, encoding: .utf8) ?? ""
                let lines = text.components(separatedBy: .newlines)

                var found: [HeavyProcess] = []

                for line in lines.dropFirst() {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { continue }
                    let parts = trimmed.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
                    guard parts.count == 3,
                          let cpu = Double(parts[0]),
                          let pid = Int32(parts[1]) else { continue }

                    let rawName = String(parts[2])
                    let shortName = (rawName as NSString).lastPathComponent

                    if !ignored.contains(shortName) && !ignored.contains(rawName) {
                        // Check if frozen
                        let isFrozen = ProcessEnergyManager.isPIDStopped(pid) || currentFrozen.contains(pid)
                        found.append(HeavyProcess(pid: pid, name: shortName, cpu: cpu, isFrozen: isFrozen))
                    }

                    if found.count >= 6 { break }
                }

                DispatchQueue.main.async {
                    self.processes = found
                    self.isScanning = false
                    self.lastRefreshed = Date()
                }
            } catch {
                DispatchQueue.main.async {
                    self.isScanning = false
                }
            }
        }
    }

    nonisolated private static func isPIDStopped(_ pid: Int32) -> Bool {
        let pipe = Pipe()
        let ps = Process()
        ps.executableURL = URL(fileURLWithPath: "/bin/ps")
        ps.arguments = ["-o", "state=", "-p", "\(pid)"]
        ps.standardOutput = pipe
        do {
            try ps.run()
            ps.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let out = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return out.hasPrefix("T")
        } catch {
            return false
        }
    }

    // MARK: - Actions: Safe Throttle & Safe Freeze

    public func freezeProcess(pid: Int32, autoResumeAfter: TimeInterval? = 15.0) {
        // SAFETY GUARD: NEVER freeze the user's active frontmost application (e.g. Chrome, Safari, Word)
        let isFrontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
        if isFrontmost {
            // Lower priority instead of freezing active app (được trả lại khi hết giờ / khi UMac thoát)
            setpriority(PRIO_PROCESS, id_t(pid), 20)
        } else {
            kill(pid, SIGSTOP)
        }
        frozenPIDs.insert(pid)
        savePausedProcesses()
        updateLocalState(pid: pid, isFrozen: !isFrontmost)

        // Safety Auto-Resume: Automatically resume after timeout so app never hangs indefinitely
        if let timeout = autoResumeAfter, timeout > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
                if self?.frozenPIDs.contains(pid) == true {
                    self?.resumeProcess(pid: pid)
                }
            }
        }
    }

    public func resumeProcess(pid: Int32) {
        kill(pid, SIGCONT)
        setpriority(PRIO_PROCESS, id_t(pid), 0)
        frozenPIDs.remove(pid)
        savePausedProcesses()
        updateLocalState(pid: pid, isFrozen: false)
    }

    // MARK: - Persistence

    private func savePausedProcesses() {
        let records: [[String: Int64]] = frozenPIDs.compactMap { pid in
            guard let start = Self.startTime(of: pid) else { return nil }
            return ["pid": Int64(pid), "start": start]
        }
        UserDefaults.standard.set(records, forKey: Self.pausedKey)
    }

    /// Gọi lúc app khởi động (không cần khởi tạo manager — manager chỉ tạo khi mở tab Phần cứng).
    public static func resumeLeftoversFromPreviousRun() {
        guard let records = UserDefaults.standard.array(forKey: pausedKey) as? [[String: Int64]],
              !records.isEmpty else { return }
        for record in records {
            guard let rawPID = record["pid"], let start = record["start"] else { continue }
            let pid = Int32(rawPID)
            // Chỉ đụng đúng tiến trình cũ: PID có thể đã được cấp lại cho tiến trình khác.
            guard startTime(of: pid) == start else { continue }
            kill(pid, SIGCONT)
            setpriority(PRIO_PROCESS, id_t(pid), 0)
            appLog("▶️ ProcessEnergy: mở lại PID \(pid) bị dừng từ lần chạy trước")
        }
        UserDefaults.standard.removeObject(forKey: pausedKey)
    }

    /// Thời điểm khởi động của tiến trình (giây Unix), dùng để nhận đúng tiến trình theo PID.
    nonisolated private static func startTime(of pid: Int32) -> Int64? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return Int64(info.pbi_start_tvsec)
    }

    private func updateLocalState(pid: Int32, isFrozen: Bool) {
        if let idx = processes.firstIndex(where: { $0.pid == pid }) {
            let p = processes[idx]
            processes[idx] = HeavyProcess(pid: p.pid, name: p.name, cpu: isFrozen ? 0.0 : p.cpu, isFrozen: isFrozen)
        }
    }
}
