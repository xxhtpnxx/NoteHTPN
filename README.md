# NoteHTPN

App soạn thảo văn bản cho iPhone jailbreak rootless, có icon riêng trên màn hình chính.

## Tính năng

- **Icon NoteHTPN trên màn hình chính**, mở như mọi app khác.
- **Dùng được bàn phím bên thứ ba** (ví dụ CopyHTPN), vì đây là app riêng chứ không chạy trong SpringBoard.
- **Giao diện nền trắng sáng**, điểm nhấn xanh cobalt: danh sách văn bản dạng thẻ vuốt ngang, tờ giấy bo góc để viết.
- **Định dạng**: hoàn tác/làm lại, đậm, nghiêng, gạch chân, tiêu đề H1/H2, danh sách chấm (Enter tự thêm dấu •), xoá định dạng.
- **Nhiều văn bản**: tạo mới, chuyển qua lại, xoá (có hỏi lại). Tự động lưu, kèm đếm từ và ký tự.
- **Xuất & chia sẻ**: Word (.docx), PDF (chữ thật, bôi chọn được), TXT, Markdown, HTML, RTF, hoặc copy chữ thuần. Sau khi chọn định dạng, bảng chia sẻ của iOS hiện ra: lưu vào Tệp, gửi Zalo, Messenger, Mail…

Văn bản được lưu tại `/var/mobile/Documents/NoteHTPN/` (mỗi văn bản một file `.rtf` + `index.plist`).

## Yêu cầu

- iOS 15 – 16, jailbreak rootless (Dopamine, palera1n rootless)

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
| `main.m`, `NHAppDelegate.m` | Khởi động app |
| `Resources/` | `Info.plist` và icon |
| `Sources/NHEditorViewController.m` | Màn hình soạn thảo, thanh công cụ, danh sách văn bản |
| `Sources/NHStore.m` | Lưu và đọc văn bản |
| `Sources/NHExporter.m` | Xuất docx / pdf / txt / md / html / rtf |
| `Sources/NHStyle.h` | Màu, font, tiện ích dùng chung |

## Ghi chú

- Từ bản 1.1.0, NoteHTPN là app (cài vào `/var/jb/Applications`), không còn hook SpringBoard nên không thể làm treo màn hình chính.
- Nếu cài xong chưa thấy icon, chạy `uicache -a` trong Terminal hoặc respring.
