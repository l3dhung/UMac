# ⚡ UMac — Tiện Ích Tất-Cả-Trong-Một Cho Mac (Apple Silicon & Intel)

[![Version](https://img.shields.io/badge/version-v1.0.5-blue.svg)](https://github.com/l3dhung/UMac/releases/latest)
[![Platform](https://img.shields.io/badge/platform-macOS%2014.0%2B-black.svg)](https://github.com/l3dhung/UMac)
[![Chip](https://img.shields.io/badge/chip-Apple%20Silicon%20%7C%20Intel-brightgreen.svg)](https://github.com/l3dhung/UMac)
[![License](https://img.shields.io/badge/license-MIT-purple.svg)](LICENSE)

> 🚀 **UMac** là app menu bar viết bằng **Swift thuần** cho máy Mac, gom nhiều tiện ích vào một icon:
>
> **Chia cửa sổ** (kiểu Rectangle) + **Chuyển cửa sổ trực quan** (kiểu AltTab) + **Lịch sử Clipboard** (kiểu Maccy) + **Dọn dẹp máy** (kiểu CleanMyMac) + **Khóa sạc 80%** (Apple Silicon) + **Màn hình ngoài** + **Nhiệt độ, quạt & công suất** + **Đo tốc độ chép file**.
>
> UMac là bản fork của [HyperMac](https://github.com/mrgoose000000-gif/HyperMac) (MIT) — xem [Tác giả & Bản quyền](#-tác-giả--bản-quyền).

---

## 📥 TẢI VỀ & CÀI ĐẶT NHANH (Trong 30 Giây)

### ⬇️ Bước 1: Tải bộ cài dựng sẵn

Bấm vào nút bên dưới để tải về phiên bản mới nhất:

[![Download UMac](<https://img.shields.io/badge/📥_TẢI_VỀ-UMac.zip_(v1.0.5)-2563EB?style=for-the-badge&logo=apple&logoColor=white>)](https://github.com/l3dhung/UMac/releases/latest/download/UMac.zip)

_(Hoặc vào trang [GitHub Releases](https://github.com/l3dhung/UMac/releases) để xem danh sách tất cả các bản phát hành)._

---

### 📦 Bước 2: Cài đặt vào máy

1. Nhấp đúp vào tệp **`UMac.zip`** vừa tải về để giải nén ra ứng dụng **`UMac.app`**.
2. **Kéo tệp `UMac.app` vào thư mục `Applications` (Ứng dụng)** của máy Mac.

---

### 🛡️ Bước 3: Mở app & Xử lý cảnh báo bảo mật macOS (Làm 1 lần duy nhất)

Do UMac là phần mềm mã nguồn mở miễn phí (chưa mua chứng chỉ Apple Developer trả phí 99$/năm), khi bạn mở app lần đầu, macOS Gatekeeper sẽ hiện thông báo:

> _"UMac Not Opened: Apple could not verify that UMac is free of malware..."_

Để mở app, bạn chỉ cần chọn **1 trong 2 cách** rất đơn giản:

#### 👉 Cách A: Dùng chuột (Không cần gõ lệnh)

1. Bấm nút **Done** trên bảng thông báo cảnh báo.
2. Mở **Cài đặt hệ thống (System Settings)** ➔ chọn mục **Quyền riêng tư & Bảo mật (Privacy & Security)**.
3. Cuộn xuống mục **Bảo mật (Security)**, bạn sẽ thấy thông báo _"UMac was blocked..."_.
4. Bấm nút **"Open Anyway" (Vẫn mở)** ➔ Quét Touch ID hoặc nhập mật khẩu máy để xác nhận.

#### 👉 Cách B: Dùng Terminal (Nhanh nhất trong 1 giây)

Mở ứng dụng **Terminal** trên Mac, dán dòng lệnh sau rồi ấn **Enter**:

```bash
xattr -cr /Applications/UMac.app
```

Sau đó mở UMac bình thường từ Spotlight (`Cmd + Space` gõ `UMac`) hoặc trong Launchpad!

---

### 🔐 Bước 4: Cấp quyền hoạt động

Để các tính năng chia cửa sổ và phím tắt hoạt động mượt mà, hãy bật 2 quyền sau:

1. **Trợ năng (Accessibility):** Vào _Cài đặt hệ thống ➔ Quyền riêng tư & Bảo mật ➔ Trợ năng_ $\rightarrow$ Gạt bật **UMac**. (Dùng để nhận phím tắt chia cửa sổ, F1/F2 và AltTab).
2. **Ghi màn hình (Screen Recording - Tùy chọn):** Vào _Quyền riêng tư & Bảo mật ➔ Ghi màn hình & Âm thanh hệ thống_ $\rightarrow$ Gạt bật **UMac** để hiển thị ảnh chụp nội dung thực tế trong thẻ chuyển tab AltTab.
3. **Quyền điều khiển sạc pin SMC (chỉ Apple Silicon):** Trong tab _Phần cứng_, bấm **Cấp quyền** và nhập mật khẩu 1 lần. Helper chỉ cho đúng tài khoản của bạn chạy 3 lệnh bật/tắt/đọc trạng thái sạc. Nếu app báo _"helper cũ không an toàn"_, bấm **Gỡ ngay**.

> 💡 **Sau khi cập nhật lên bản mới:** UMac tự kiểm tra và khôi phục quyền Trợ năng. Nếu macOS hiện hộp thoại xin quyền, bạn chỉ cần bật lại **UMac** trong _Trợ năng_ — không cần xoá app khỏi danh sách rồi thêm lại. Trường hợp hiếm vẫn bị kẹt, xem [mục 5 trong FAQ](#-câu-hỏi-thường-gặp-faq).

---

## 🎮 BẢNG HƯỚNG DẪN SỬ DỤNG & PHÍM TẮT

UMac nằm gọn gàng trên thanh Menu Bar góc trên bên phải (biểu tượng `⌘`). Dưới đây là phím tắt **mặc định** — đổi được hết trong tab **Cài đặt** (bấm vào ô phím tắt rồi nhấn tổ hợp mới):

### 🪟 1. Chia Cửa Sổ (Thay thế Rectangle)

Điều khiển cửa sổ siêu tốc độ trễ 0ms, tự động căn chuẩn tỷ lệ khi chuyển màn hình:

| Thao tác                      | Phím tắt mặc định                      | Mô tả                                 |
| :---------------------------- | :------------------------------------- | :------------------------------------ |
| **Nửa trái**                  | `⌃ Control + ⌥ Option + ←`             | Cửa sổ chiếm 50% bên trái             |
| **Nửa phải**                  | `⌃ Control + ⌥ Option + →`             | Cửa sổ chiếm 50% bên phải             |
| **Toàn màn hình**             | `⌃ Control + ⌥ Option + ↑`             | Phóng to cửa sổ đầy màn hình          |
| **Căn giữa**                  | `⌃ Control + ⌥ Option + ↓`             | Thu cửa sổ về chính giữa màn hình     |
| **Chuyển sang màn hình khác** | `⌃ Control + ⌥ Option + ⌘ Command + →` | Chuyển cửa sổ sang màn hình phụ/chính |

---

### 🔀 2. Chuyển Đổi Cửa Sổ Trực Quan (Thay thế AltTab)

Trình chuyển đổi cửa sổ dạng xem trước trực quan (Thumbnail Live Preview) cực xịn:

- **Mở trình chuyển đổi:** Nhấn giữ **`⌘ Command + Tab`** hoặc `⌥ Option + Tab`. Muốn giữ `⌘Tab` gốc của macOS, chọn **Chỉ ⌥Tab** trong tab Cài đặt.
- **Chuẩn MRU:** Đảo nhanh giữa 2 cửa sổ gần nhất chỉ bằng 1 cú nhấp thả.
- **Điều hướng:**
  - Bấm `Tab` để chọn tiếp, bấm `~` để lùi lại.
  - Bấm phím **`W`**: Đóng nhanh cửa sổ đang chọn.
  - Bấm phím **`Q`**: Thoát hẳn ứng dụng đó (`Quit`).
  - Bấm phím **`Esc`**: Hủy chuyển đổi.

---

### 📋 3. Lịch Sử Clipboard (Thay thế Maccy)

Lưu trữ lịch sử văn bản, hình ảnh, liên kết, mã màu đã sao chép:

- **Mở Clipboard:** Bấm **`⌘ Command + ⇧ Shift + C`** (đổi được trong tab Cài đặt; `⌘⇧V` để dành cho "Dán và khớp kiểu" của macOS).
- **Dán siêu tốc:** Bấm phím số **`1` đến `9`** để dán tức thì dòng tương ứng vào văn bản mà không cần click chuột.
- **Thao tác nhanh:**
  - Bấm **`↵ Enter`**: Dán mục đang chọn.
  - Bấm **`⌥ Option + P`**: Ghim / Bỏ ghim mục quan trọng lên đầu.
  - Bấm **`⌥ Option + ⌫ Delete`**: Xóa mục khỏi lịch sử.
  - Gõ chữ để tìm kiếm nhanh nội dung trong lịch sử.
- **Bảo mật:** Tự động phát hiện và bỏ qua mật khẩu từ Keychain, 1Password, Bitwarden...

---

### 🔋 4. Khóa Sạc Pin 80% & Sleep Guard (Thay thế AlDente Pro)

Bảo vệ phần cứng tối đa, đặc biệt phù hợp cho các dòng MacBook cắm sạc liên tục:

- **Khóa sạc ở 80% (SMC AC Bypass):** Ghi trực tiếp vào chip điều khiển nguồn Apple Silicon, ngắt dòng điện vào cell pin khi đạt 80%. Máy chuyển sang chạy điện củ sạc 100%, triệt tiêu nguy cơ phồng pin, chai pin.
- **Nút Sạc Đầy (Top-Up 100%):** Bấm nút sạc đầy tạm thời khi chuẩn bị mang máy ra ngoài.
- **Sleep Guard:** Tự động duy trì lệnh ngắt sạc khi gập máy và tự tắt Bluetooth để chống tụt pin qua đêm (0% hao hụt pin).

---

### 🖥️ 5. Màn Hình Ngoài & Chỉnh Độ Sáng (Thay thế BetterDisplay)

- **Chỉnh sáng màn hình ngoài bằng `F1 / F2`:** Bấm phím F1/F2 trên bàn phím Mac để tăng/giảm độ sáng màn hình rời. Hiện làm tối bằng phần mềm (bảng gamma), chưa chỉnh đèn nền qua DDC/CI.
- **Ngắt mềm màn ngoài (Software Sleep):** Tắt tạm thời tín hiệu màn ngoài khi không dùng mà không cần rút dây cáp Type-C/HDMI.

---

### 🧹 Dọn Dẹp Máy (Tương tự CleanMyMac)

Tab **Dọn dẹp** trên menu UMac:

- **Rác hệ thống:** bộ nhớ đệm, nhật ký, cache Xcode/Simulator, npm, Gradle. Không đụng dữ liệu của Apple; app đang chạy được tự bỏ chọn.
- **Gỡ ứng dụng:** gỡ app kèm dữ liệu sót lại trong `~/Library` (Application Support, Caches, Preferences, Containers...).
- **File lớn:** tìm file > 100 MB / 500 MB / 1 GB / 5 GB trong thư mục người dùng bằng Spotlight.
- **An toàn:** mọi thứ chỉ được **chuyển vào Thùng rác** — vẫn khôi phục được bằng _Đưa trở lại_ cho tới khi bạn dọn Thùng rác.
- **Hủy file vĩnh viễn:** chọn file/thư mục nhạy cảm → UMac ghi đè dữ liệu ngẫu nhiên, đổi tên, xoá hẳn (không qua Thùng rác) và dọn ảnh xem trước. Phải gõ `HỦY` để xác nhận. Trên SSD, lớp bảo đảm thật là **FileVault** — UMac kiểm tra và cảnh báo nếu đang tắt, cũng như khi file còn bản ở iCloud, bản nhân bản APFS hoặc Time Machine (UMac không xoá được các bản đó).

---

### ☕ 6. Chống Ngủ Màn Hình (Thay thế Amphetamine)

- Nhấp vào biểu tượng ly cafe trên menu UMac để giữ màn hình luôn sáng khi đang render video, tải file nặng hoặc thuyết trình (`15 phút`, `30 phút`, `1 giờ`, `Vô hạn`).

---

### 🖱️ 7. Mẹo Chuột: Mở Mission Control Siêu Nhanh

- Nhấp đồng thời **Chuột Trái + Chuột Phải** (hoặc nhấn giữ chuột trái rồi click chuột phải) $\rightarrow$ UMac sẽ lập tức mở **Mission Control** mà không cần với tay lên bàn phím!

---

## ❓ CÂU HỎI THƯỜNG GẶP (FAQ)

<details>
<summary><b>1. Máy Mac chip Intel có dùng được UMac không?</b></summary>

> **Có.** UMac tự nhận diện loại chip (có thể chọn tay ở thẻ _Nhiệt độ & Cảm biến_).
>
> - Chạy trên cả hai: chia cửa sổ, AltTab, Clipboard, Dọn dẹp, chống ngủ, đo tốc độ chép file, thông tin pin.
> - Trên Intel: nhiệt độ, tốc độ quạt và công suất được đọc qua SMC (chỉ đọc, không cần quyền admin).
> - **Chỉ Apple Silicon:** khóa sạc 80% và hiệu chuẩn pin.

</details>

<details>
<summary><b>2. Dùng bàn phím cơ ngoài (Aula, Keychron, RK...) bấm F3 lại bị chuyển tab?</b></summary>

> Hiện tượng này là do firmware của bàn phím cơ ngoài ở chế độ Windows tự động phát macro `Cmd+Tab` khi bấm F3.
>
> **Cách xử lý:**
>
> - Bấm **`Fn + F3`** để gửi tín hiệu F3 nguyên bản.
> - Hoặc dùng phím tắt chuẩn macOS: **`Control + Mũi tên lên (⌃ + ↑)`** để mở Mission Control.
> - Hoặc click đồng thời **Chuột Trái + Chuột Phải** để mở Mission Control bằng chuột.

</details>

<details>
<summary><b>3. Làm thế nào để UMac tự động chạy khi mở máy Mac?</b></summary>

> Mở UMac ➔ tab **Cài đặt** ➔ bật **Mở cùng máy**. Nếu macOS báo đang chặn, bấm **Mở Cài đặt** rồi bật UMac trong *Mục đăng nhập*.

</details>

<details>
<summary><b>4. Cập nhật phiên bản mới như thế nào?</b></summary>

> Bạn không cần tải lại thủ công! Chỉ cần bấm vào icon UMac trên Menu Bar ➔ Bấm nút **"Kiểm tra cập nhật"** ở chân trang. Khi có bản mới, app sẽ hiển thị nội dung cập nhật, tự tải về và nâng cấp 1-chạm trong 2 giây.

</details>

<details>
<summary><b>5. Cập nhật xong thì mất quyền Trợ năng / phím tắt không chạy?</b></summary>

> Đây là di chứng của kiểu ký **ad-hoc**: mỗi bản build có "danh tính" (cdhash) khác nhau nên macOS coi là app mới và vô hiệu hoá quyền cũ — entry trong System Settings vẫn trông như đang bật nhưng không có tác dụng.
>
> UMac tự phát hiện và khôi phục: app reset entry TCC bị kẹt rồi hiện lại hộp thoại xin quyền. Bạn chỉ cần bật **UMac** trong _Trợ năng_.
>
> Bản phát hành được ký bằng chứng chỉ cố định, nên các lần cập nhật sau **không mất quyền nữa**.
>
> Nếu vẫn kẹt, làm thủ công:
>
> ```bash
> tccutil reset Accessibility com.l3dhung.umac
> open /Applications/UMac.app
> ```
>
> rồi bật lại UMac trong _Cài đặt hệ thống ➔ Quyền riêng tư & Bảo mật ➔ Trợ năng_.

</details>

---

## 🛠️ Dành Cho Lập Trình Viên (Tự Biên Dịch Từ Mã Nguồn)

Yêu cầu: macOS 14.0 trở lên (Apple Silicon hoặc Intel), Xcode Command Line Tools.

```bash
# 1. Clone mã nguồn
git clone https://github.com/l3dhung/UMac.git
cd UMac

# 2. (Khuyên dùng, 1 lần) Tạo chứng chỉ ký cố định để không mất quyền Trợ năng sau mỗi lần build
./scripts/setup-signing-identity.sh

# 3. Biên dịch, cài vào /Applications và chạy
./build.sh
```

---

## 📝 Nhật Ký Phiên Bản (Changelog)

### [v1.0.5] — 2026-11-29

- 👀 **Không còn "mất" UMac sau tai thỏ:** khi thanh menu quá đầy, macOS giấu biểu tượng UMac sau tai thỏ màn hình nên trông như app đã thoát. Giờ UMac tự phát hiện và gửi thông báo hướng dẫn cách lấy lại chỗ.
- 🚪 **Mở lại UMac** từ Spotlight, Launchpad hay Finder khi nó đang chạy sẽ hiện ngay bảng điều khiển — kể cả khi biểu tượng đang bị che. Bấm vào thông báo của UMac cũng mở bảng.

### [v1.0.4] — 2026-11-28

- 🩹 **Hết khựng máy sau khi mở nắp:** việc bật/tắt Bluetooth và khoá sạc lúc gập/mở máy (Sleep Guard) chạy nền, không còn chặn bàn phím/chuột toàn hệ thống — nguyên nhân phải Force Quit.
- 🔥 **Hủy file vĩnh viễn** (tab Dọn dẹp → Hủy file): ghi đè dữ liệu ngẫu nhiên, đổi tên, xoá hẳn không qua Thùng rác, dọn ảnh xem trước; gõ `HỦY` để xác nhận. Kiểm tra FileVault và cảnh báo bản sao ở iCloud, bản nhân bản APFS, Time Machine.
- 🧊 Tiến trình đang bị tạm dừng luôn được mở lại khi UMac thoát hoặc khởi động lại sau Force Quit/crash; app đang dùng không còn bị hạ ưu tiên vĩnh viễn.

### [v1.0.3] — 2026-11-20

- ⚙️ **Tab Cài đặt** (thay cho tab Phím tắt) với thẻ *Chung*: bật **Mở cùng máy** bằng một công tắc.
- ⌨️ **Tự đổi phím tắt:** chia cửa sổ (thêm *Nửa trên*, *Nửa dưới*), chuyển màn hình, mở Clipboard. Bấm vào ô phím rồi nhấn tổ hợp mới; có nút khôi phục mặc định. Chọn phím mở bảng chuyển cửa sổ: ⌘Tab + ⌥Tab, chỉ ⌥Tab (giữ ⌘Tab của macOS) hoặc chỉ ⌘Tab.
- 🔔 **Thông báo mang tên và icon UMac** thay cho Script Editor. Tin thường không phát âm thanh; báo cáo hao pin khi mở nắp chỉ hiện khi hao từ 3%.
- ⚠️ **Đổi phím mặc định:** chuyển cửa sổ sang màn hình khác giờ là `⌃⌥⌘←/→` (vì `⌥⌘←/→` là phím chuyển tab của trình duyệt); Clipboard chỉ mở bằng `⌘⇧C` (để `⌘⇧V` cho "Dán và khớp kiểu"). Có thể gán lại trong tab Cài đặt.
- 🐞 Công tắc *Chia cửa sổ* giờ tắt được phím tắt thật; bộ tự cập nhật không còn báo bản mới trước khi file tải về sẵn sàng.

### [v1.0.2] — 2026-11-20

- 🧠 **Sửa lỗi rò rỉ bộ nhớ nghiêm trọng** (có từ HyperMac): mỗi phím gõ, cú click bị giữ lại trong bộ nhớ, app phình tới hàng trăm MB sau một ngày. Giờ UMac chỉ dùng khoảng 14 MB và không tăng theo thời gian.
- 🔋 **Gần như không tốn CPU khi rảnh** (~0,1% thay vì 1–4%): nhiệt độ chỉ đọc khi bạn mở bảng hoặc bật hiện trên Menu Bar; pin chuyển sang nhận thông báo từ macOS thay vì hỏi liên tục.
- 🌡 Sửa rò rỉ bộ nhớ của bộ đọc nhiệt độ trên máy chip M.
- 📋 Lịch sử Clipboard gom các lần lưu và ghi tuần tự, luôn lưu kịp khi thoát app.

### [v1.0.1] — 2026-10-31

- 🎨 **Icon mới:** chữ "U" vươn thành mũi tên đi lên trên khuôn bo góc chuẩn macOS, vẽ vector ở mọi kích thước nên rõ nét cả ở cỡ 16 px.

### [v1.0.0] — 2026-10-31

Bản phát hành đầu tiên của UMac, fork từ HyperMac v1.6.0.

- 🧹 **Tab Dọn dẹp:** rác hệ thống (cache, log, Xcode, npm/Gradle), gỡ app kèm file sót, tìm file lớn. Mọi thứ chỉ chuyển vào Thùng rác.
- 💻 **Hỗ trợ Mac Intel:** % và sức khỏe pin đúng (Intel báo theo mAh), 30+ cảm biến nhiệt, tốc độ quạt, công suất CPU/GPU/hệ thống qua SMC; công tắc chọn loại chip.
- 🔐 **Helper khóa sạc an toàn hơn:** cài vào thư mục chỉ root ghi được, sudoers chỉ cho đúng user và 3 lệnh cố định; tự gỡ helper "ALL ALL NOPASSWD" của HyperMac cũ.
- 🛡️ **Bộ tự cập nhật kiểm tra chữ ký** trước khi cài; file tạm nằm trong thư mục riêng của user.
- 🩹 Quyền Trợ năng được khôi phục đúng cả khi đổi chữ ký mà giữ nguyên phiên bản.
- 🔧 Sửa lỗi biên dịch trên máy Intel.

Lịch sử trước đó: xem [changelog của HyperMac](https://github.com/mrgoose000000-gif/HyperMac#-nhật-ký-phiên-bản-changelog).

---

## 👤 Tác Giả & Bản Quyền

- **UMac** do [Mr.HL](https://github.com/l3dhung) phát triển, dựa trên **HyperMac** của **Nguyễn Khắc Đại** ([@khacdai24](https://github.com/khacdai24)) & [mrgoose000000-gif](https://github.com/mrgoose000000-gif).
- Phát hành miễn phí dưới giấy phép **[MIT License](LICENSE)**.
- Thành phần bên thứ ba: công cụ `Resources/smc` (dùng cho khóa sạc trên Apple Silicon) thuộc dự án smcFanControl, giấy phép **GPL-2.0** — xem [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
