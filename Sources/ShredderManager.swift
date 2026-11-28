import AppKit
import Foundation

// MARK: - Models

enum ShredWarning: Hashable {
    /// Nằm trong iCloud Drive: iCloud giữ bản trong "Đã xoá gần đây" 30 ngày.
    case iCloud
    /// Bản nhân bản APFS dùng chung dữ liệu với file khác — hủy file này không xoá nội dung ở bản kia.
    case sharedClone
    /// Không ghi được (bị khoá, thiếu quyền) — sẽ thất bại.
    case notWritable

    var text: String {
        switch self {
        case .iCloud: return "Trong iCloud Drive: iCloud vẫn giữ bản trong “Đã xoá gần đây” 30 ngày."
        case .sharedClone: return "Là bản nhân bản APFS: nội dung còn trong file gốc/bản sao kia."
        case .notWritable: return "Bị khoá hoặc thiếu quyền ghi — sẽ không hủy được."
        }
    }
}

struct ShredItem: Identifiable, Equatable {
    var id: URL { url }
    let url: URL
    let isDirectory: Bool
    let fileCount: Int
    let size: Int64
    let warnings: Set<ShredWarning>
}

// MARK: - Shredder

/// Hủy file vĩnh viễn: ghi đè 1 lượt dữ liệu ngẫu nhiên, ép ghi xuống ổ, cắt về 0 byte,
/// đổi tên ngẫu nhiên rồi xoá hẳn (không qua Thùng rác), cuối cùng dọn bộ đệm Quick Look.
///
/// Trên SSD + APFS, ghi đè không bảo đảm xoá được khối vật lý cũ (wear leveling, copy-on-write);
/// lớp bảo đảm thật là FileVault — dữ liệu đã mã hoá, xoá xong + TRIM thì không công cụ khôi phục
/// nào đọc lại được. UI phải nói rõ điều đó và các bản sao nằm ngoài tầm (iCloud, Time Machine).
///
/// Không ghi tên/đường dẫn file ra log: log cũng là một dấu vết.
@MainActor
final class ShredderManager: ObservableObject {
    static let shared = ShredderManager()

    @Published private(set) var items: [ShredItem] = []
    @Published private(set) var isFileVaultOn: Bool?
    @Published private(set) var hasTimeMachineSnapshots = false
    @Published private(set) var hasTimeMachineDestination = false
    @Published private(set) var isShredding = false
    @Published private(set) var progress: Double = 0
    @Published var message: String?
    @Published private(set) var rejectedMessage: String?

    var totalSize: Int64 { items.reduce(0) { $0 + $1.size } }
    var totalFiles: Int { items.reduce(0) { $0 + $1.fileCount } }

    private let queue = DispatchQueue(label: "com.umac.shredder", qos: .userInitiated)

    // MARK: Environment checks

    func refreshEnvironment() {
        Task.detached(priority: .utility) {
            let fileVault = Self.run("/usr/bin/fdesetup", ["status"])
            let snapshots = Self.run("/usr/bin/tmutil", ["listlocalsnapshots", "/"])
            let destination = Self.run("/usr/bin/tmutil", ["destinationinfo"])
            await MainActor.run {
                self.isFileVaultOn = fileVault.map { $0.contains("FileVault is On") }
                // Snapshot cập nhật hệ điều hành (com.apple.os.update-*) chỉ chứa hệ thống, không chứa dữ liệu.
                self.hasTimeMachineSnapshots = snapshots?.contains("com.apple.TimeMachine") ?? false
                self.hasTimeMachineDestination = destination.map { !$0.contains("No destinations") && $0.contains("Name") } ?? false
            }
        }
    }

    // MARK: Selection

    func chooseFiles() {
        let panel = NSOpenPanel()
        panel.title = "Chọn file hoặc thư mục cần hủy vĩnh viễn"
        panel.prompt = "Chọn"
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.resolvesAliases = false

        // Giữ bảng UMac mở trong lúc chọn file (popover tự đóng khi cửa sổ khác nhận focus).
        AppDelegate.shared?.setPopoverPinned(true)
        NSApp.activate()
        panel.begin { [weak self] response in
            MainActor.assumeIsolated {
                AppDelegate.shared?.setPopoverPinned(false)
                guard response == .OK else { return }
                self?.add(panel.urls)
            }
        }
    }

    func add(_ urls: [URL]) {
        message = nil
        rejectedMessage = nil
        var accepted: [URL] = []
        var rejected = 0
        for url in urls {
            let standardized = url.standardizedFileURL
            if Self.isAllowed(standardized) && !items.contains(where: { $0.url == standardized }) {
                accepted.append(standardized)
            } else if !Self.isAllowed(standardized) {
                rejected += 1
            }
        }
        if rejected > 0 {
            rejectedMessage = "Bỏ qua \(rejected) mục: chỉ hủy được nội dung trong thư mục người dùng hoặc ổ ngoài, không hủy cả thư mục hệ thống/thư mục gốc."
        }
        guard !accepted.isEmpty else { return }

        Task.detached(priority: .userInitiated) {
            let inspected = accepted.map(Self.inspect)
            await MainActor.run { self.items.append(contentsOf: inspected) }
        }
    }

    func remove(_ item: ShredItem) {
        items.removeAll { $0.id == item.id }
    }

    func clear() {
        items = []
        message = nil
        rejectedMessage = nil
    }

    // MARK: Shredding

    func shredAll() {
        guard !items.isEmpty, !isShredding else { return }
        isShredding = true
        progress = 0
        message = nil
        let targets = items
        let totalBytes = max(1, targets.reduce(0) { $0 + $1.size })

        queue.async {
            var doneBytes: Int64 = 0
            var shredded = 0
            var failed = 0
            for item in targets {
                let result = Self.shred(item.url) { bytes in
                    doneBytes += bytes
                    let fraction = Double(doneBytes) / Double(totalBytes)
                    DispatchQueue.main.async { self.progress = min(1, fraction) }
                }
                shredded += result.shredded
                failed += result.failed
            }
            // Xoá ảnh xem trước đã lưu đệm (Quick Look) để không còn hình thu nhỏ của file đã hủy.
            _ = Self.run("/usr/bin/qlmanage", ["-r", "cache"])
            appLog("🔥 Shredder: hủy \(shredded) file, lỗi \(failed)")

            DispatchQueue.main.async {
                self.isShredding = false
                self.progress = 1
                self.items.removeAll { !FileManager.default.fileExists(atPath: $0.url.path) }
                self.message = failed == 0
                    ? "Đã hủy vĩnh viễn \(shredded) file."
                    : "Đã hủy \(shredded) file; \(failed) file không hủy được (bị khoá hoặc thiếu quyền) và vẫn còn trong danh sách."
            }
        }
    }

    // MARK: - Workers (chạy nền)

    /// Chỉ cho hủy nội dung trong thư mục người dùng hoặc ổ ngoài; chặn chính các thư mục gốc
    /// (Desktop, Documents, Library…), thư mục hệ thống và bản thân UMac.
    nonisolated static func isAllowed(_ url: URL) -> Bool {
        let path = url.path
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        let protectedHomeFolders = ["", "Desktop", "Documents", "Downloads", "Library", "Pictures", "Movies",
                                    "Music", "Applications", "Public", "Sites", "Library/Mobile Documents"]
        if protectedHomeFolders.contains(where: { path == (home as NSString).appendingPathComponent($0) }) {
            return false
        }
        if path.hasPrefix(Bundle.main.bundlePath) { return false }

        if path.hasPrefix(home + "/") { return true }
        // Ổ ngoài: /Volumes/<tên>/… (không cho hủy cả gốc ổ)
        let parts = url.pathComponents
        return parts.count > 3 && parts[1] == "Volumes"
    }

    nonisolated static func inspect(_ url: URL) -> ShredItem {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        var files: [URL] = []
        if isDir.boolValue {
            let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey],
                                                            options: [], errorHandler: { _, _ in true })
            while let child = enumerator?.nextObject() as? URL {
                if (try? child.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true {
                    files.append(child)
                }
            }
        } else {
            files = [url]
        }

        var size: Int64 = 0
        var warnings = Set<ShredWarning>()
        let keys: Set<URLResourceKey> = [.fileSizeKey, .isUbiquitousItemKey, .mayShareFileContentKey, .isWritableKey, .isSymbolicLinkKey]
        for file in files {
            guard let values = try? file.resourceValues(forKeys: keys) else { continue }
            if values.isSymbolicLink == true { continue }
            size += Int64(values.fileSize ?? 0)
            if values.isUbiquitousItem == true { warnings.insert(.iCloud) }
            if values.mayShareFileContent == true { warnings.insert(.sharedClone) }
            if values.isWritable == false { warnings.insert(.notWritable) }
        }
        if url.path.contains("/Library/Mobile Documents/") { warnings.insert(.iCloud) }
        return ShredItem(url: url, isDirectory: isDir.boolValue, fileCount: max(files.count, isDir.boolValue ? 0 : 1),
                         size: size, warnings: warnings)
    }

    /// Hủy một file hoặc cả thư mục (file trước, thư mục rỗng sau). Không đi theo symlink.
    nonisolated static func shred(_ url: URL, onBytes: (Int64) -> Void) -> (shredded: Int, failed: Int) {
        var shredded = 0
        var failed = 0
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])

        if values?.isSymbolicLink == true {
            // Chỉ xoá liên kết, không đụng file đích.
            return unlink(url.path) == 0 ? (1, 0) : (0, 1)
        }

        if values?.isDirectory == true {
            let children = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,
                                                                         options: [])) ?? []
            for child in children {
                let result = shred(child, onBytes: onBytes)
                shredded += result.shredded
                failed += result.failed
            }
            if failed == 0 {
                let renamed = renameRandomly(url) ?? url
                if rmdir(renamed.path) != 0 { failed += 1 }
            }
            return (shredded, failed)
        }

        return shredFile(url, onBytes: onBytes) ? (1, 0) : (0, 1)
    }

    nonisolated private static func shredFile(_ url: URL, onBytes: (Int64) -> Void) -> Bool {
        let fd = open(url.path, O_WRONLY | O_NOFOLLOW)
        guard fd >= 0 else { return false }

        var info = stat()
        guard fstat(fd, &info) == 0 else { close(fd); return false }
        _ = fcntl(fd, F_NOCACHE, 1)

        // 1. Ghi đè toàn bộ nội dung bằng dữ liệu ngẫu nhiên.
        let chunkSize = 1 << 20
        var buffer = [UInt8](repeating: 0, count: chunkSize)
        var remaining = Int64(info.st_size)
        var ok = lseek(fd, 0, SEEK_SET) == 0
        while ok && remaining > 0 {
            let count = Int(min(Int64(chunkSize), remaining))
            arc4random_buf(&buffer, count)
            var written = 0
            while written < count {
                let n = buffer.withUnsafeBytes { write(fd, $0.baseAddress! + written, count - written) }
                if n <= 0 { ok = false; break }
                written += n
            }
            remaining -= Int64(written)
            onBytes(Int64(written))
        }
        // 2. Ép ghi xuống ổ, rồi cắt về 0 byte.
        if ok { ok = fcntl(fd, F_FULLFSYNC) == 0 || fsync(fd) == 0 }
        if ok { ok = ftruncate(fd, 0) == 0 }
        if ok { _ = fcntl(fd, F_FULLFSYNC) }
        close(fd)
        guard ok else { return false }

        // 3. Đổi tên ngẫu nhiên (xoá tên gốc khỏi thư mục) rồi xoá hẳn — không qua Thùng rác.
        let target = renameRandomly(url) ?? url
        return unlink(target.path) == 0
    }

    nonisolated private static func renameRandomly(_ url: URL) -> URL? {
        let random = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString.replacingOccurrences(of: "-", with: ""))
        return rename(url.path, random.path) == 0 ? random : nil
    }

    nonisolated private static func run(_ tool: String, _ arguments: [String]) -> String? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
