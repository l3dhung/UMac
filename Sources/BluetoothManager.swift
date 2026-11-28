import Foundation
import AppKit

// MARK: - Bluetooth Manager (Native IOBluetooth Dynamic Bridge)

/// Bật/tắt chạy trên hàng đợi riêng (serial) — xem `setPower(_:)`.
public final class BluetoothManager: @unchecked Sendable {
    public static let shared = BluetoothManager()

    private typealias GetPowerStateFunc = @convention(c) () -> Int32
    private typealias SetPowerStateFunc = @convention(c) (Int32) -> Int32

    private var getPowerState: GetPowerStateFunc?
    private var setPowerState: SetPowerStateFunc?
    private var isLoaded: Bool = false

    private init() {
        loadFramework()
    }

    private func loadFramework() {
        guard let handle = dlopen("/System/Library/Frameworks/IOBluetooth.framework/IOBluetooth", RTLD_LAZY) else {
            return
        }
        if let symGet = dlsym(handle, "IOBluetoothPreferenceGetControllerPowerState") {
            getPowerState = unsafeBitCast(symGet, to: GetPowerStateFunc.self)
        }
        if let symSet = dlsym(handle, "IOBluetoothPreferenceSetControllerPowerState") {
            setPowerState = unsafeBitCast(symSet, to: SetPowerStateFunc.self)
        }
        isLoaded = (getPowerState != nil && setPowerState != nil)
    }

    public var isAvailable: Bool {
        guard isLoaded else { return false }
        // Crucial TCC privacy guard: Never call IOBluetooth if the bundle lacks NSBluetoothAlwaysUsageDescription!
        // Without this key in Info.plist, macOS TCC kernel daemon instantly aborts the app with SIGABRT!
        guard Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") != nil else {
            return false
        }
        return true
    }

    private let queue = DispatchQueue(label: "com.umac.bluetooth", qos: .userInitiated)

    public var isPowerOn: Bool {
        guard isAvailable, let getPower = getPowerState else { return true }
        return getPower() != 0
    }

    /// Đổi nguồn Bluetooth ngoài luồng chính: bật lại bộ điều khiển có thể mất vài giây,
    /// chạy trên main sẽ làm event tap (bàn phím/chuột toàn hệ thống) khựng theo.
    public func setPower(_ on: Bool) {
        guard isAvailable, let setPower = setPowerState else { return }
        queue.async {
            let started = Date()
            _ = setPower(on ? 1 : 0)
            appLog("📶 Bluetooth \(on ? "bật" : "tắt") (\(Int(Date().timeIntervalSince(started) * 1000)) ms)")
        }
    }
}
