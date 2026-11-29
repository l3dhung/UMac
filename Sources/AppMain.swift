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

        // Cảnh báo khi biểu tượng bị tai thỏ che (thanh menu đầy) — trông như UMac đã thoát
        observeStatusItemVisibility()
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
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    /// Mở bảng điều khiển. Nếu biểu tượng đang bị che (tai thỏ / thanh menu đầy) thì
    /// neo bảng vào một điểm nhìn thấy được ở mép phải thanh menu thay vì vị trí bị che.
    func showPopover() {
        guard !popover.isShown else {
            popover.contentViewController?.view.window?.makeKey()
            return
        }
        DisplayManager.shared.refreshDisplays()
        if let button = statusItem.button, !StatusItemVisibility.isHidden(button) {
            fallbackAnchor?.orderOut(nil)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        } else {
            let anchor = makeFallbackAnchor()
            anchor.orderFrontRegardless()
            guard let view = anchor.contentView else { return }
            popover.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        }
        NSApp.activate()
        popover.contentViewController?.view.window?.makeKey()
    }

    /// Mở lại UMac (Spotlight, Launchpad, Finder) khi nó đang chạy ⇒ hiện bảng điều khiển.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPopover()
        return false
    }

    // MARK: Biểu tượng bị che

    private var fallbackAnchor: NSWindow?
    private var visibilityCheck: DispatchWorkItem?
    private var wasHidden = false
    private var lastHiddenWarning: Date?

    /// Cửa sổ 1×1 trong suốt ngay dưới thanh menu, mép phải màn hình chính — làm điểm neo cho popover.
    private func makeFallbackAnchor() -> NSWindow {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? .zero
        let frame = NSRect(x: visible.maxX - 200, y: visible.maxY - 1, width: 1, height: 1)
        if let window = fallbackAnchor {
            window.setFrame(frame, display: false)
            return window
        }
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.level = .statusBar
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .transient]
        fallbackAnchor = window
        return window
    }

    private func observeStatusItemVisibility() {
        let center = NotificationCenter.default
        let schedule: @Sendable (Notification) -> Void = { _ in
            Task { @MainActor in AppDelegate.shared?.scheduleVisibilityCheck() }
        }
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main, using: schedule)
        if let window = statusItem.button?.window {
            center.addObserver(forName: NSWindow.didMoveNotification, object: window, queue: .main, using: schedule)
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: schedule)
        workspace.addObserver(forName: NSWorkspace.sessionDidBecomeActiveNotification, object: nil, queue: .main, using: schedule)
        scheduleVisibilityCheck(delay: 3)
    }

    /// Gom các sự kiện liên tiếp (app khác thêm/bớt biểu tượng, đổi màn hình) rồi kiểm tra một lần.
    private func scheduleVisibilityCheck(delay: TimeInterval = 1.5) {
        visibilityCheck?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.checkStatusItemVisibility() }
        }
        visibilityCheck = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func checkStatusItemVisibility() {
        guard let button = statusItem.button else { return }
        let hidden = StatusItemVisibility.isHidden(button)
        defer { wasHidden = hidden }
        guard hidden, !wasHidden else { return }

        appLog("👀 Biểu tượng UMac trên thanh menu đang bị che (tai thỏ hoặc thanh menu đầy)")
        // Tối đa một lần mỗi 12 giờ để không làm phiền khi biểu tượng nhảy ra/vào liên tục.
        if let last = lastHiddenWarning, Date().timeIntervalSince(last) < 12 * 3600 { return }
        lastHiddenWarning = Date()
        postUserNotification(
            title: "Biểu tượng UMac đang bị che",
            body: "Thanh menu đã đầy nên biểu tượng nằm sau tai thỏ. Bấm vào đây hoặc mở UMac từ Spotlight để hiện bảng; giữ ⌘ và kéo bớt biểu tượng khác ra khỏi thanh menu để lấy lại chỗ.",
            level: .warning
        )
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
        fallbackAnchor?.orderOut(nil)
    }
}

// MARK: - Status item visibility

@MainActor
enum StatusItemVisibility {
    /// `true` khi biểu tượng nằm sau/bên trái tai thỏ hoặc ngoài mọi màn hình. macOS đẩy biểu tượng
    /// thừa ra đó khi thanh menu hết chỗ và không có API báo điều này (occlusionState của cửa sổ
    /// status item luôn là "không hiện" trên macOS 26, kể cả khi đang hiện) ⇒ chỉ dựa vào hình học.
    static func isHidden(_ button: NSStatusBarButton) -> Bool {
        guard let window = button.window else { return true }
        let frame = window.frame
        guard frame.width > 0,
              let screen = NSScreen.screens.first(where: { $0.frame.intersects(frame) }) else {
            return true
        }
        guard screen.auxiliaryTopLeftArea != nil, let right = screen.auxiliaryTopRightArea else {
            return false // màn không có tai thỏ
        }
        // Trên màn có tai thỏ, biểu tượng chỉ được vẽ bên phải tai thỏ. Biểu tượng bị đẩy ra
        // khi hết chỗ có thể nằm ngay sau tai thỏ hoặc hẳn sang trái (macOS 26: x ≈ 440–500).
        // auxiliaryTop*Area tính theo toạ độ của màn hình đó.
        let notchMaxX = screen.frame.minX + right.minX
        return frame.midX < notchMaxX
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
