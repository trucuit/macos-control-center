# Requirements: macos-control-center

**Defined:** 2026-03-01
**Core Value:** Cho phép kiểm soát nhanh mọi tiến trình quan trọng trên macOS bằng một CLI gọn, dễ nhớ, không cần mở nhiều công cụ hệ thống.

## v1 Requirements

### Discovery

- [ ] **DISC-01**: User có thể liệt kê app GUI đang chạy với PID, tên, bundle id, trạng thái active.
- [ ] **DISC-02**: User có thể lọc danh sách app theo từ khóa.
- [ ] **DISC-03**: User có thể liệt kê process đang chạy với PID, PPID, state, CPU, MEM, command.
- [ ] **DISC-04**: User có thể lọc danh sách process theo từ khóa.
- [ ] **DISC-05**: User có thể liệt kê launch services đang đăng ký qua launchctl.
- [ ] **DISC-06**: User có thể lọc danh sách service theo từ khóa label.

### Control

- [ ] **CTRL-01**: User có thể gửi SIGTERM đến một process theo PID.
- [ ] **CTRL-02**: User có thể quit app theo bundle id hoặc app name.
- [ ] **CTRL-03**: User có thể force quit app bằng cờ `--force`.
- [ ] **CTRL-04**: User có thể start service theo launchctl label.
- [ ] **CTRL-05**: User có thể stop service theo launchctl label.
- [ ] **CTRL-06**: User có thể restart service theo launchctl label.

### UX/Operability

- [ ] **OPS-01**: CLI có `help` rõ ràng cho toàn bộ command.
- [ ] **OPS-02**: CLI trả thông báo lỗi dễ hiểu khi command fail.
- [ ] **OPS-03**: CLI exit code = 1 khi lỗi để dễ tích hợp script.

## v2 Requirements

### Safety

- **SAFE-01**: Cơ chế allowlist/denylist để ngăn kill nhầm process hệ thống.
- **SAFE-02**: Cơ chế xác nhận tương tác trước khi stop service nhạy cảm.

### Monitoring

- **MON-01**: Watch mode để theo dõi thay đổi app/process theo thời gian thực.
- **MON-02**: Xuất JSON/CSV để tích hợp dashboard.

### Platform Integration

- **PLAT-01**: Tích hợp menu bar app (SwiftUI) dùng chung core logic CLI.
- **PLAT-02**: Tích hợp shortcut actions.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Remote control nhiều máy | Chưa cần cho bài toán local-first |
| Tự động chạy với quyền root | Tăng rủi ro bảo mật và khó kiểm soát |
| Tích hợp endpoint cloud | Không cần thiết cho phiên bản đầu |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| DISC-01..DISC-06 | Phase 1 | In Progress |
| CTRL-01..CTRL-06 | Phase 2 | In Progress |
| OPS-01..OPS-03 | Phase 3 | In Progress |

**Coverage:**
- v1 requirements: 15 total
- Mapped to phases: 15
- Unmapped: 0

---
*Requirements defined: 2026-03-01*
*Last updated: 2026-03-01 after initialization*
