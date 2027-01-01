# iKeyboard — Typewriter iOS Custom Keyboard (`.ipa`)

Ứng dụng bàn phím iOS (`UIInputViewController`) lấy cảm hứng từ thiết kế máy đánh chữ cơ khí của **Soybean° (`@soybonjour`)**, tích hợp thêm **Clipboard nhiều mục kiểu Windows `Win + V`** và **bộ gõ Tiếng Việt Telex** offline.

## Tính năng chính

- **UI/UX Typewriter chuẩn bản gốc**:
  - Khung nền xám bạc mát bo góc, chiều cao gọn tương đương bàn phím mặc định iOS.
  - Phím tròn lõm viền kim loại kép, phông serif nét thanh, vùng chạm phủ kín ô lưới.
  - Hiệu ứng nhấn phím lún xuống, chuyển mặt xám lạnh kèm **hệ thanh cần gạt thép dọc đặt ngay sau phím** chuyển động theo từng lần gõ và cặp lò xo dưới phím Spacebar.
  - Phím **Backspace đỏ** đặc trưng + hỗ trợ nhấn giữ xóa nhanh theo từ.
  - **Layer `123` / `#+=`** và **Numpad `3×4`** (có chữ phụ T9 & thanh giằng ngang — tự kích hoạt khi vào ô nhập số hoặc bật thủ công từ menu `2×2`).
  - Tùy chọn thêm giao diện **Darkmatter** (tối).
- **Clipboard nhiều mục (`Win + V`)**:
  - Lưu tới 40 đoạn văn bản (đồng bộ giữa App chính và Bàn phím qua App Group `group.com.ikeyboard.shared`).
  - Chạm trực tiếp từng mục để **dán liên tiếp nhiều đoạn** mà không đóng bảng clipboard.
  - Hỗ trợ **Ghim (Pin)** mẫu văn bản hay dùng, xóa lẻ, xóa các mục chưa ghim và thêm mẫu thủ công trong App.
- **Âm thanh cơ khí & Haptic**:
  - 6 file âm thanh cơ khí procedural (`click_1..3`, `space_clunk`, `backspace_tick`, `return_ding`, tổng ~31 KB) chạy ở chế độ `ambient` không ngắt nhạc nền.
- **Tiếng Việt Telex & tiện ích gõ**:
  - Bật/tắt nhanh `Telex VI / EN` trong menu `2×2`, vuốt trái/phải trên Spacebar để di chuyển con trỏ, gợi ý từ nhẹ bằng `UITextChecker`.

## Cách build file `.ipa` (không cần máy Mac)

1. Push toàn bộ thư mục `d:\Projects\iKeyboard` lên một repository GitHub.
2. Mở tab **Actions** trên GitHub → chạy workflow **Build iKeyboard IPA** (chạy tự động khi push lên `main`/`master` hoặc nhấn **Run workflow**).
3. Sau khi build & test thành công (~3–5 phút), tải artifact **`iKeyboard-unsigned-ipa`** (`iKeyboard-unsigned.ipa`).
4. Cài `iKeyboard-unsigned.ipa` lên iPhone bằng **SideStore**, **AltStore**, **Sideloadly** hoặc **TrollStore**.

> Nếu bạn có máy Mac cài Xcode & XcodeGen:
> ```bash
> brew install xcodegen
> python3 scripts/generate_sounds.py
> xcodegen generate
> open iKeyboard.xcodeproj
> ```

## Kích hoạt trên iPhone sau khi cài

1. Vào **Cài đặt** → **Cài đặt chung** → **Bàn phím** → **Bàn phím** → **Thêm bàn phím mới…** → chọn **iKeyboard**.
2. Chạm lại vào **iKeyboard** → bật **Cho phép truy cập đầy đủ (Allow Full Access)** để dùng âm thanh cơ khí, haptic, đồng bộ theme và bảng **Clipboard nhiều mục**.
3. Mở app **iKeyboard** để thử gõ ở cả chế độ **Ghi chú (QWERTY)** và **Nhập số (Numpad 3×4)**.
