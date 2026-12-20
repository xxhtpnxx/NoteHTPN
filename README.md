# NoteHTPN

Trình soạn thảo văn bản nổi ngay trên màn hình chính iPhone (tweak SpringBoard, rootless).

## Tính năng

- **Nút bút nổi** màu xanh trên SpringBoard: kéo đi đâu cũng được, thả ra tự dính vào mép màn hình.
- **Màn hình soạn thảo** dạng tấm trượt lên: dải xanh cobalt phía trên, danh sách văn bản dạng thẻ vuốt ngang, tờ giấy bo góc để viết.
- **Định dạng**: hoàn tác/làm lại, đậm, nghiêng, gạch chân, tiêu đề H1/H2, danh sách chấm (Enter tự thêm dấu •), xoá định dạng.
- **Nhiều văn bản**: tạo mới, chuyển qua lại, xoá (có hỏi lại). Tự động lưu, kèm đếm từ và ký tự.
- **Xuất & chia sẻ**: Word (.docx), PDF (chữ thật, bôi chọn được), TXT, Markdown, HTML, RTF, hoặc copy chữ thuần. Sau khi chọn định dạng, bảng chia sẻ của iOS hiện ra: lưu vào Tệp, gửi Zalo, Messenger, Mail…
- Hỗ trợ chế độ sáng/tối.

Văn bản được lưu tại `/var/mobile/Documents/NoteHTPN/` (mỗi văn bản một file `.rtf` + `index.plist`).

## Yêu cầu

- iOS 15 – 16, jailbreak rootless (Dopamine, palera1n rootless)
- ElleKit hoặc Substrate (có sẵn với Dopamine)

## Build

### Cách 1: GitHub Actions (không cần máy Mac)

Mỗi lần push, workflow **Build NoteHTPN** tự build. Vào tab **Actions** → lần chạy mới nhất → tải **NoteHTPN-deb** ở mục Artifacts.

### Cách 2: Theos trên máy

```sh
make package FINALPACKAGE=1
```

File `.deb` nằm trong thư mục `packages/`. Cài bằng Sileo, Zebra hoặc Filza.

## Cấu trúc

| File | Vai trò |
| --- | --- |
| `Tweak.x` | Hook SpringBoard, cửa sổ chạm xuyên và nút nổi |
| `Sources/NHEditorViewController.m` | Màn hình soạn thảo, thanh công cụ, danh sách văn bản |
| `Sources/NHStore.m` | Lưu và đọc văn bản |
| `Sources/NHExporter.m` | Xuất docx / pdf / txt / md / html / rtf |
| `Sources/NHStyle.h` | Màu, font, tiện ích dùng chung |

## Ghi chú an toàn

Giao diện được dựng **bất đồng bộ** sau khi SpringBoard khởi động xong, không bao giờ bắt luồng chính phải chờ — tránh lỗi watchdog làm SpringBoard bị kill.
