# AGENTS.md — UMac

> Tài liệu cho AI coding agent và người đóng góp, đọc trước khi sửa dự án.
> Cập nhật: **2026-11-29 (v1.0.5)**.

## 1. Tổng quan

- **UMac** là app menu bar thuần Swift cho macOS 14+ (Apple Silicon & Intel), dùng SwiftPM + AppKit + SwiftUI. Fork từ HyperMac v1.6.0.
- Bundle ID `com.l3dhung.umac`, chạy ẩn Dock (`LSUIElement`). Repo phát hành: `l3dhung/UMac`.
- Tính năng: chia cửa sổ, AltTab, lịch sử Clipboard, Dọn dẹp, khóa sạc 80% (Apple Silicon), màn hình ngoài, chống ngủ, nhiệt độ/quạt/công suất, đo tốc độ chép file.
- Giấy phép: MIT (`LICENSE`, giữ bản quyền HyperMac gốc). `Resources/smc` là **GPL-2.0** (smcFanControl) — xem `THIRD_PARTY_NOTICES.md`; không gộp nó vào MIT.

## 2. Build & kiểm tra

```bash
swift build -c release   # chỉ biên dịch
./build.sh --no-run      # build + đóng gói build/UMac.app + build/UMac.zip, không cài
./build.sh               # build + cài /Applications/UMac.app + chạy (tắt UMac đang chạy trước)
./build.sh --no-run --universal   # bản phát hành: binary arm64 + x86_64 (CI dùng lệnh này)
```

- Chỉ cần Command Line Tools; không dùng Xcode project.
- Build phải **0 warning**. Giữ `swift-tools-version: 5.9` (Swift 5 language mode).
- Log runtime: `/tmp/umac.log` (`appLog()` trong `Sources/Logger.swift`).
- Icon app được vẽ bằng code: sửa `scripts/make-icon.swift` rồi chạy `swift scripts/make-icon.swift` để tạo lại `Resources/AppIcon.icns` (thêm đường dẫn `.png` để chỉ xuất ảnh xem trước 1024px).
- `build.sh` tự gỡ `HyperMac.app`/`DisplayControl.app` cũ và chép `LICENSE`, `THIRD_PARTY_NOTICES.md`, `GPL-2.0.txt` vào gói app.

## 3. Bản đồ mã nguồn

| File | Vai trò |
|---|---|
| `AppMain.swift` | Entry point, `AppDelegate`, status item, popover |
| `Views.swift` | UI chính: header, tab bar, tab Màn hình / Phần cứng / Phím tắt |
| `CleanerViews.swift` | UI tab Dọn dẹp (Rác, Gỡ app, File lớn, Hủy file) |
| `ShredderManager.swift` | Hủy file vĩnh viễn: ghi đè ngẫu nhiên → F_FULLFSYNC → cắt 0 byte → đổi tên ngẫu nhiên → unlink; kiểm tra FileVault/iCloud/clone/Time Machine |
| `KeyInterceptor.swift` | CGEventTap toàn cục: phím tắt, media keys, phím trong HUD |
| `WindowManager.swift` + `AltTabOverlayView.swift` | AltTab: liệt kê cửa sổ AX/CG, MRU, thumbnail nền |
| `WindowSnapManager.swift` | Chia cửa sổ, chuyển màn hình |
| `ClipboardManager.swift` + `ClipboardOverlayView.swift` | Lịch sử clipboard, giới hạn/retention, HUD |
| `CleanerManager.swift` | Dọn rác, gỡ app, tìm file lớn |
| `BatteryManager.swift` | Thông tin pin, khóa sạc, cài/gỡ helper (chỉ Apple Silicon) |
| `ThermalManager.swift` | Nhận diện chip, nhiệt độ HID (Apple Silicon) hoặc SMC (Intel), trạng thái thermal |
| `IntelSMCReader.swift` | Đọc SMC trên Intel (chỉ đọc): nhiệt `T***`, quạt `F*`, công suất `P***` |
| `DiskSpeedManager.swift` | Tốc độ đọc/ghi ổ vật lý, LAN/NAS, tiến trình đang chép |
| `ProcessEnergyManager.swift` | Danh sách tiến trình ngốn CPU, tạm dừng/tiếp tục |
| `DisplayManager.swift` + `OSDManager.swift` + `IOKitBridge.swift` | Độ sáng, ngắt mềm màn ngoài, OSD |
| `VirtualDisplayManager.swift` + `VirtualDisplayBridge/` | Màn hình ảo (Obj-C bridge) |
| `CaffeinateManager.swift` | Chống ngủ màn hình |
| `BluetoothManager.swift` | Tắt/bật Bluetooth cho Sleep Guard |
| `UpdateManager.swift` | Kiểm tra/tải/cài bản cập nhật |
| `AccessibilityRecovery.swift` | Tự reset entry TCC hỏng và xin lại quyền Trợ năng |
| `UserNotification.swift` | `postUserNotification(level:)` qua UNUserNotificationCenter (tên + icon UMac); thẻ góc màn hình khi không có quyền |
| `Shortcuts.swift` | Mô hình phím tắt (`KeyCombo`, `ShortcutAction`, `ShortcutStore`), bảng tra cho event tap, ô ghi phím |
| `SettingsViews.swift` | Thẻ Chung (Mở cùng máy, Thông báo), chọn phím AltTab, lưới phím tắt |
| `LaunchAtLogin.swift` | Mở cùng máy qua `SMAppService.mainApp` |
| `PrivilegedHelper.swift` | Gọi `sudo -n umac-power <lệnh>` trực tiếp (không qua shell), chạy nền, giới hạn 5s |

## 4. Quy ước

- UI và log dùng **tiếng Việt**; tên biến/hàm tiếng Anh.
- Manager là `@MainActor` `ObservableObject`, cập nhật state UI trên main thread.
- Việc nặng (`Process`, quét file, IOKit lặp) chạy nền; đối tượng chỉ dùng trên một serial queue thì đánh dấu `@unchecked Sendable` kèm comment nói rõ queue đó.
- `UserDefaults` dùng key có tiền tố rõ ràng (`clipboard_*`, `cleaner_*`, `battery_*`, `hardware_platform`…).
- Không hardcode đường dẫn máy dev. Không để hook debug/giả lập trong code chạy thật.
- **Không tự tạo tag/release hay push** khi chưa được người dùng xác nhận.

## 5. Ghi chú kỹ thuật theo tính năng

### Luồng chính phải luôn rảnh
- Event tap (`.defaultTap`) chạy trên main run loop: luồng chính đứng bao lâu thì **bàn phím/chuột toàn hệ thống khựng bấy lâu** (tới khi macOS tắt tap vì timeout). Không gọi việc chờ (`Process.waitUntilExit`, IOBluetooth, IPC chậm) trên main.
- Gập/mở máy (Sleep Guard): bật/tắt Bluetooth qua `BluetoothManager.setPower(_:)` (hàng đợi riêng); helper khoá sạc qua `PrivilegedHelper.run` (nền, timeout 5s). Trước v1.0.4 cả hai chạy đồng bộ trên main — nguyên nhân máy "treo" phải Force Quit sau khi mở nắp.
- Tiến trình bị đóng băng (SIGSTOP) / hạ ưu tiên được lưu ở `energy_paused_processes` (PID + thời điểm khởi động); `resumeLeftoversFromPreviousRun()` chạy lúc khởi động và lúc thoát để không bỏ lại tiến trình đứng vĩnh viễn khi UMac bị Force Quit/crash.

### Biểu tượng menu bar bị che
- Máy có tai thỏ: thanh menu hết chỗ thì macOS đẩy biểu tượng ra sau tai thỏ (hoặc sang trái tai thỏ trên macOS 26) mà không báo gì ⇒ người dùng tưởng UMac đã thoát.
- `StatusItemVisibility.isHidden` chỉ dựa vào hình học (`frame.midX < mép phải tai thỏ`, lấy từ `auxiliaryTopRightArea`): `occlusionState` của cửa sổ status item luôn là "không hiện" trên macOS 26 nên không dùng được.
- Kiểm tra lại khi cửa sổ biểu tượng di chuyển, đổi màn hình, thức dậy, mở khoá phiên; chuyển sang bị che thì log và gửi thông báo `.warning` (tối đa 12 giờ một lần).
- Mở lại UMac (Spotlight/Launchpad, `applicationShouldHandleReopen`) hoặc bấm thông báo của UMac ⇒ `showPopover()`; khi biểu tượng bị che, popover neo vào cửa sổ 1×1 trong suốt ở mép phải thanh menu.
- Thử: chạy một app tạm có status item rộng ~420pt, khởi động lại UMac ⇒ log `Biểu tượng UMac … bị che`; `open -a UMac` ⇒ bảng hiện ở góc phải.

### AltTab & phím tắt
- `refreshWindows()` không chụp thumbnail đồng bộ; `beginThumbnailCapture()` chụp nền, có `thumbnailGeneration` để huỷ khi HUD đóng.
- `AXUIElementSetMessagingTimeout` = 0.05s. `KeyInterceptor` gọi `handleModifierReleased()` khi nhả `⌘/⌥`.
- Callback CGEventTap phải trả `Unmanaged.passUnretained(event)` (hoặc `nil` để nuốt sự kiện). `passRetained` làm rò rỉ mọi sự kiện đi qua tap — HyperMac ≤ 1.6 / UMac ≤ 1.0.1 phình tới ~270 MB sau 27 giờ. Kiểm tra bằng `heap $(pgrep -x UMac) | grep -E " (HIDEvent|CGEvent) "` (phải không tăng).
- Không có quyền thì `start()` thử lại mỗi 1.5s và chỉ log lần đầu; `DisplayManager` ngừng kiểm tra quyền khi tap đã chạy và bật lại nếu `stop()` (quyền bị thu hồi).

### Phím tắt tuỳ chỉnh
- Mỗi `ShortcutAction` một `KeyCombo` (mã phím + ⌃⌥⇧⌘), lưu `UserDefaults["shortcut_<action>"]`; `Data()` rỗng = người dùng đã xoá. Mặc định: ⌃⌥←/→/↑/↓, ⌃⌥⌘←/→ (⌥⌘←/→ là phím chuyển tab của trình duyệt), ⌘⇧C.
- `ShortcutStore.publishTable()` dựng `gShortcutTable[lookupKey]`; event tap tra bảng (main thread). Chia cửa sổ tôn trọng `gIsSnapEnabled`, Clipboard tôn trọng `gIsClipboardEnabled`.
- Ghi phím: `gIsRecordingShortcut` → tap nuốt mọi keyDown và chuyển cho `handleRecorded` (không kích hoạt phím tắt cũ). ⎋ huỷ, ⌫ xoá; bắt buộc có ⌘/⌥/⌃ hoặc là F1–F12; trùng thì gỡ khỏi thao tác cũ. Đóng popover sẽ huỷ ghi.
- `gAltTabTrigger`: ⌘Tab + ⌥Tab / chỉ ⌥Tab / chỉ ⌘Tab (`alttab_trigger`).

### Thông báo
- `NotificationLevel`: `.info` im lặng (passive), `.warning` có âm thanh, `.critical` time-sensitive. Delegate `willPresent` vẫn hiện banner khi popover đang mở.
- Không có quyền: `.info` bỏ qua, `.warning/.critical` hiện `ToastPanel` góc trên phải. Không dùng `osascript` (hiện dưới tên Script Editor).
- Báo cáo Sleep Guard chỉ gửi khi hao ≥ 3%; báo cáo đầy đủ vẫn ở tab Phần cứng.

### Clipboard
- Lưu đĩa được gom 1 giây và ghi tuần tự trên `saveQueue`; `applicationWillTerminate` gọi `flushPendingSave()`.
- `maxItemsCount = 0` là không giới hạn; `autoCleanupDays` (0/7/30/90) chỉ xoá mục chưa ghim.
- Phím trong HUD: `1–9` (khi ô tìm kiếm rỗng), `↑/↓`, `↵`, `⌥P`, `⌥⌫`, `⎋`; `⌘`/`⌃` được thả qua.
- Bỏ qua nội dung có cờ `org.nspasteboard.ConcealedType`/`TransientType`/`AutoGeneratedType` và cờ riêng của 1Password, KeePassX, LastPass.

### Dọn dẹp
- Rác: `~/Library/Caches`, `~/Library/Logs`, DerivedData / CoreSimulator Caches / iOS DeviceSupport, npm, Gradle, `~/.cache` (mặc định không chọn). Bỏ `com.apple.*` và cache dịch vụ Apple không tiền tố; cache app đang chạy mặc định không chọn.
- Gỡ app: chỉ khớp **chính xác** bundle ID hoặc tên app (≥ 4 ký tự) trong `~/Library`; không gỡ khi app đang chạy.
- File lớn: `mdfind` theo kích thước; bỏ `~/Library`, thư mục ẩn, symlink, file trong gói (`.app`, `.photoslibrary`, `.framework`…). Không chọn sẵn.
- Xoá luôn là `NSWorkspace.recycle` (vào Thùng rác). Không xoá vĩnh viễn, không dùng root — trừ mục **Hủy file**.
- **Hủy file** (`ShredderManager`): chỉ trong thư mục người dùng hoặc `/Volumes/<ổ>/…`; chặn thư mục nhà và thư mục gốc (Desktop, Documents, Library…), hệ thống, chính UMac. Symlink chỉ xoá liên kết. Xác nhận bằng gõ `HỦY` (bỏ dấu cũng được).
- Trên SSD/APFS ghi đè không bảo đảm xoá khối vật lý — bảo đảm thật là FileVault; UI phải nói rõ và cảnh báo bản sao ngoài tầm: iCloud (`isUbiquitousItem`), bản nhân bản APFS (`mayShareFileContent`), snapshot/ổ Time Machine. Không ghi tên/đường dẫn file đã hủy ra log.

### Pin & helper khóa sạc
- Apple Silicon báo `CurrentCapacity/MaxCapacity` theo %; Intel theo **mAh** và không có `NominalChargeCapacity`. `refreshBatteryInfo()` nhận diện theo dữ liệu (`MaxCapacity > 100` ⇒ mAh). `TimeRemaining = 65535` ⇒ chưa ước lượng.
- Helper: `/Library/PrivilegedHelperTools/com.l3dhung.umac/{umac-power,smc}` (root:wheel). Sudoers `/etc/sudoers.d/umac_power` chỉ cho user đã cài chạy `status | charge-on | charge-off`, kiểm tra bằng `visudo -cf`.
- `install-helper.sh install <user> <smc> <helper>` / `uninstall`; cả hai gỡ helper cũ của HyperMac (`displaycontrol_power` kiểu `ALL ALL NOPASSWD`, `hypermac_power`).
- Nhịp đọc pin: macOS báo thay đổi qua `IOPSNotificationCreateRunLoopSource`; timer chỉ là lưới an toàn — 3.5s khi popover mở, 15s khi đang khóa sạc/hiệu chuẩn, 60s khi chỉ theo dõi.
- `smc` chỉ có arm64 và khóa `CHTE` chỉ có trên Apple Silicon ⇒ Intel hiện "chưa hỗ trợ". App **không bao giờ ghi SMC** ngoài helper này.

### Nhiệt độ & cảm biến
- `HardwarePlatform.detected` dùng `hw.optional.arm64` (đúng cả khi chạy qua Rosetta). Người dùng có thể ép nền tảng (`hardware_platform` = `auto|appleSilicon|intel`); chỉ đổi nguồn cảm biến, helper vẫn theo phần cứng thật.
- Chỉ đọc cảm biến khi có người xem: 2.5s khi popover mở, 5s khi bật nhiệt độ trên Menu Bar, còn lại dừng hẳn (`updatePolling()`).
- Apple Silicon: IOHID event system (`PMU tdie/tdev`, `battery`, `NAND`, `tcal`). Các hàm `*Copy*` trả đối tượng +1 nên khai báo `Unmanaged` và giải phóng sau mỗi lần đọc.
- Intel: `IntelSMCReader` mở user client `AppleSMC` (selector 2, struct 80 byte), duyệt `#KEY` một lần (~0.3s, trên `smcQueue`), giữ khóa `T***` trả 10–125°C.

### Đo tốc độ chép file
- Mặc định tắt (`disk_speed_enabled`); chỉ lấy mẫu khi popover mở (`popoverDidShow/Close`).
- Ổ vật lý: `IOMedia` `Whole = true` có cha là `IOBlockStorageDriver` (tránh đếm trùng với `AppleAPFSContainerScheme`); bỏ disk image.
- NAS: host từ `getmntinfo` → `route -n get` → byte counter interface qua `NET_RT_IFLIST2` (là tốc độ card mạng, có thể lẫn traffic khác).
- `sample()` và `reset()` của `DiskSpeedSampler` đều chạy trên cùng serial queue.

### Bộ tự cập nhật
- Nguồn chuẩn: GitHub Releases của `l3dhung/UMac` (chỉ release đã đăng mới có file để tải). `version.json` trên `main` chỉ dùng khi API lỗi, và chỉ khi HEAD tới file tải về trả 200 — vì `version.json` đổi ngay khi đẩy code, trước khi CI build xong.
- Bản tải về phải thoả Designated Requirement của app đang chạy (`SecStaticCodeCheckValidity`: cùng bundle ID + cùng chứng chỉ). Bản build ad-hoc không tự cập nhật — chủ ý.
- File tạm trong `FileManager.temporaryDirectory/UMacUpdate` (quyền 700).

## 6. Chứng chỉ ký & quyền Trợ năng

Ký ad-hoc làm cdhash đổi mỗi lần build ⇒ macOS thu hồi quyền Trợ năng. Dùng chứng chỉ self-signed cố định:

```bash
./scripts/setup-signing-identity.sh   # 1 lần: tạo "UMac Self-Signed" trong ~/.umac-signing (mode 700)
./build.sh                            # tự dùng identity này; override bằng UMAC_SIGN_IDENTITY
```

- Designated Requirement = `identifier "com.l3dhung.umac" and certificate root = H"…"` ⇒ không phụ thuộc nội dung binary, quyền giữ qua mọi lần build.
- Không tạo lại cert/key đã phát hành (root hash đổi ⇒ mọi người mất quyền một lần).
- `AccessibilityRecovery`: nếu chưa có quyền và bản build (phiên bản + cdhash) chưa từng reset, chạy `tccutil reset Accessibility com.l3dhung.umac` rồi hiện prompt — mỗi bản build chỉ một lần.
- **Không commit** `~/.umac-signing/` hay `.p12` (`.gitignore` đã chặn `*.p12`, `*.p12.base64`).

### Ký bản phát hành trên GitHub Actions

1. `./scripts/export-ci-signing.sh` → `~/.umac-signing/ci-signing.p12(.base64)` + mật khẩu.
2. Thêm secret `UMAC_SIGNING_P12_BASE64` và `UMAC_SIGNING_P12_PASSWORD` (nên dùng `gh secret set … < file` để tránh dán sai).
3. Push tag `vX.Y.Z` ⇒ `.github/workflows/release.yml` (runner `macos-15`; GitHub đã ngừng `macos-14` — khi job bị huỷ với lỗi "configuration … is not supported" thì nâng runner) import vào keychain tạm, build, verify `Authority=UMac Self-Signed`, phát hành `UMac.zip`. Thiếu secret ⇒ fallback ad-hoc kèm cảnh báo.

Bẫy đã gặp (đừng sửa lại thành sai):
- p12 phải xuất dạng **legacy** (`openssl pkcs12 -export -legacy`), nếu không `security import` trên runner macOS 14 báo sai mật khẩu.
- Không dùng `security find-identity -v` (cert tự ký trên runner là untrusted nên `-v` trả 0 identity).
- Không dùng `base64 --decode` (macOS chỉ có `-D`); workflow decode bằng `python3`, fallback `openssl base64 -d -A`.
- Keychain tạm phải được thêm vào **search list**, `codesign --keychain` một mình không đủ.

Khuyến nghị bảo mật repo: environment `release` có required reviewer giữ 2 secret, ruleset chặn force-push `main`, giới hạn allowed actions, bật 2FA.

## 7. Kiểm thử thủ công sau khi sửa

1. `./build.sh` không có warning; app chạy, `/tmp/umac.log` có `KeyInterceptor: Active`.
2. `⌘Tab` hiện HUD gần như tức thì; `⌃⌥←/→/↑/↓` chia cửa sổ.
3. `⌘⇧C`: thử `1–9`, `↑↓`, `↵`, `⌥P`, `⌥⌫`, `⎋`.
4. Tab Dọn dẹp: quét rác, xem chi tiết, dọn một mục nhỏ rồi "Đưa trở lại" từ Thùng rác.
5. Tab Phần cứng: % và sức khỏe pin hợp lý; thẻ nhiệt độ có số liệu (Intel: log `IntelSMCReader: … cảm biến nhiệt`).
6. Bật "Chép file", chạy `dd if=/dev/zero of=/tmp/dstest.bin bs=1m count=600` ⇒ thấy tốc độ ghi; xoá file sau khi thử.

Máy đã kiểm thử: MacBook Pro 13" 2018 (Intel i5-8259U, macOS 15) và MacBook Pro 14" M1 Pro (macOS 26.6): helper khóa sạc đọc `CHTE` đúng, cảm biến HID hoạt động.
