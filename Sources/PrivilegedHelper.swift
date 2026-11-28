import Foundation

/// Gọi helper khoá sạc (`umac-power`) qua `sudo -n` — trực tiếp, không qua shell.
///
/// Luôn chạy trên hàng đợi nền và có giới hạn thời gian: trước đây lệnh chạy qua `zsh -c`
/// ngay trên luồng chính lúc gập máy; nếu lệnh bị đóng băng giữa chừng khi máy ngủ, luồng
/// chính đứng theo, kéo event tap (bàn phím/chuột toàn hệ thống) khựng sau khi mở máy.
enum PrivilegedHelper {
    private static let queue = DispatchQueue(label: "com.umac.helper", qos: .utility)

    /// `completion` chạy trên main thread với stdout và việc lệnh có thoát mã 0 hay không.
    static func run(_ action: String,
                    timeout: TimeInterval = 5,
                    completion: (@MainActor @Sendable (_ output: String, _ succeeded: Bool) -> Void)? = nil) {
        queue.async {
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
            process.arguments = ["-n", BatteryManager.helperPath, action]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            process.standardInput = FileHandle.nullDevice

            var output = ""
            var succeeded = false
            do {
                try process.run()
                let killer = DispatchWorkItem {
                    if process.isRunning {
                        appLog("⚠️ PrivilegedHelper: '\(action)' quá \(Int(timeout))s — huỷ")
                        process.terminate()
                    }
                }
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: killer)
                // Đọc trước khi chờ thoát để tiến trình không kẹt vì đầy pipe.
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                killer.cancel()
                output = String(decoding: data, as: UTF8.self)
                succeeded = process.terminationReason == .exit && process.terminationStatus == 0
            } catch {
                appLog("⚠️ PrivilegedHelper: không chạy được '\(action)': \(error.localizedDescription)")
            }

            if let completion {
                DispatchQueue.main.async { completion(output, succeeded) }
            }
        }
    }
}
