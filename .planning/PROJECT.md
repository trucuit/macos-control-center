# macos-control-center

## What This Is

`macos-control-center` là một công cụ CLI viết bằng Swift để quan sát và điều khiển app, process, service đang chạy trên macOS. Công cụ tập trung vào nhu cầu vận hành cá nhân: xem trạng thái nhanh, dừng tiến trình/app gây vấn đề, và thao tác với launch services từ terminal.

## Core Value

Cho phép kiểm soát nhanh mọi tiến trình quan trọng trên macOS bằng một CLI gọn, dễ nhớ, không cần mở nhiều công cụ hệ thống.

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] Liệt kê đầy đủ app GUI đang chạy kèm PID và bundle id
- [ ] Liệt kê process hệ thống với khả năng lọc theo từ khóa
- [ ] Liệt kê launch services và hỗ trợ start/stop/restart theo label
- [ ] Quit app theo bundle id hoặc tên app
- [ ] Kill process theo PID với thông báo lỗi rõ ràng

### Out of Scope

- Giao diện desktop GUI/AppKit/SwiftUI riêng — ưu tiên CLI nhanh trước
- Tự động escalate quyền admin/sudo — tránh hành vi ngầm, để user kiểm soát

## Context

- Nền tảng: macOS (Apple Silicon)
- Ngôn ngữ: Swift 6, build qua Swift Package Manager
- Nguồn dữ liệu runtime:
  - App GUI: `NSWorkspace.shared.runningApplications`
  - Process: `/bin/ps`
  - Services: `/bin/launchctl`
- Bài toán chính: gom nhiều thao tác giám sát/điều khiển hệ thống vào một interface thống nhất.

## Constraints

- **Platform**: Chỉ hỗ trợ macOS — phụ thuộc AppKit/launchctl.
- **Permissions**: Nhiều system service cần quyền cao hơn user hiện tại.
- **Safety**: Không mặc định force kill; dùng `SIGTERM` để giảm rủi ro.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Bắt đầu với CLI thay vì GUI | Ship nhanh, dễ test và dùng ngay trong terminal | — Pending |
| Dùng lệnh hệ thống (`ps`, `launchctl`) | Nguồn dữ liệu chuẩn của macOS, ổn định và quen thuộc | — Pending |
| Giữ command set nhỏ, dễ nhớ | Tối ưu thao tác vận hành hằng ngày | — Pending |

---
*Last updated: 2026-03-01 after initialization*
