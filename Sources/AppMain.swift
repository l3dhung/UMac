import SwiftUI
import AppKit

private func displayReconfigCallback(
    display: CGDirectDisplayID,
    flags: CGDisplayChangeSummaryFlags,
    userInfo: UnsafeMutableRawPointer?
) {
    DispatchQueue.main.async {
        MainActor.assumeIsolated {
            DisplayManager.shared.refreshDisplays()
        }
    }
}

// MARK: - App Delegate

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    /// Cho các phần khác (ví dụ hộp thoại chọn file) giữ bảng mở tạm thời.
    static weak var shared: AppDelegate?

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        // Menu bar only app (no Dock icon)
        NSApp.setActivationPolicy(.accessory)

        // Initialize Popover
        let pop = NSPopover()
        pop.contentSize = NSSize(width: 380, height: 570)
        pop.behavior = .transient
        pop.delegate = self
        pop.contentViewController = NSHostingController(
            rootView: MainView(displayManager: DisplayManager.shared)
        )
        self.popover = pop

        // Initialize Status Item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "command.circle.fill", accessibilityDescription: "UMac")
            button.action = #selector(togglePopover)
            button.target = self
        }

        // Nhiệt độ CPU hiển thị cạnh icon trên Menu Bar (tuỳ chọn)
        ThermalManager.shared.onMenuBarUpdate = { [weak self] text in
            guard let button = self?.statusItem.button else { return }
            if let text = text, !text.isEmpty {
                button.title = " \(text)"
                button.imagePosition = .imageLeading
            } else {
                button.title = ""
                button.imagePosition = .imageOnly
            }
        }
        ThermalManager.shared.updateMenuBarDisplay()

        // Mở lại tiến trình còn bị dừng nếu lần trước UMac bị Force Quit/crash khi đang đóng băng
        ProcessEnergyManager.resumeLeftoversFromPreviousRun()

        // Xin quyền thông báo (hiện với tên & icon UMac) — chỉ hỏi lần đầu
        UMacNotifier.shared.requestAuthorization()

        // Tự khôi phục quyền Accessibility nếu vừa update làm mất quyền
        AccessibilityRecovery.handleLaunch()

        // Start Global Key Interceptor (F1/F2, AltTab, Snapping, Clipboard)
        KeyInterceptor.shared.start()

        // Eagerly initialize Clipboard Manager
        _ = ClipboardManager.shared

        // Register for display reconfiguration
        CGDisplayRegisterReconfigurationCallback(displayReconfigCallback, nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        ClipboardManager.shared.flushPendingSave()
        // Danh sách đã lưu sẵn mỗi lần đóng băng — không cần khởi tạo manager lúc thoát.
        ProcessEnergyManager.resumeLeftoversFromPreviousRun()
        VirtualDisplayManager.shared.destroyVirtualDisplay()
    }

    /// `true`: bảng không tự đóng khi cửa sổ khác nhận focus (dùng khi mở NSOpenPanel).
    func setPopoverPinned(_ pinned: Bool) {
        popover?.behavior = pinned ? .applicationDefined : .transient
    }

    @objc func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            // Update displays before showing
            DisplayManager.shared.refreshDisplays()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // Bật/tắt bộ đo tốc độ chép file theo vòng đời popover (chỉ chạy khi bảng mở).
    func popoverDidShow(_ notification: Notification) {
        DiskSpeedManager.shared.setPopoverVisible(true)
        ThermalManager.shared.setPopoverVisible(true)
        BatteryManager.shared.setPopoverVisible(true)
        DisplayManager.shared.checkAccessibility()
    }

    func popoverDidClose(_ notification: Notification) {
        DiskSpeedManager.shared.setPopoverVisible(false)
        ThermalManager.shared.setPopoverVisible(false)
        BatteryManager.shared.setPopoverVisible(false)
        ShortcutStore.shared.cancelRecording()
    }
}

// MARK: - App Main

@main
@MainActor
enum UMacMain {
    static let delegate = AppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = delegate
        app.run()
    }
}
