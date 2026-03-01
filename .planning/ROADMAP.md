# Roadmap: macos-control-center

**Version:** v0.1
**Created:** 2026-03-01

## Phase 1: Runtime Discovery

**Goal:** Có thể quan sát đầy đủ app/process/service đang chạy trên macOS.

- Implement `list apps [filter]`
- Implement `list processes [filter]`
- Implement `list services [filter]`
- Chuẩn hóa output hiển thị và tổng số kết quả

**Requirements covered:** DISC-01..DISC-06

## Phase 2: Runtime Control

**Goal:** Có thể điều khiển app/process/service trực tiếp từ CLI.

- Implement `kill <pid>`
- Implement `quit-app <bundle-id-or-name> [--force]`
- Implement `service start|stop|restart <label>`
- Chuẩn hóa thông báo thành công/thất bại

**Requirements covered:** CTRL-01..CTRL-06

## Phase 3: Operability and Safety Baseline

**Goal:** Tăng độ an toàn và khả năng vận hành script.

- Hoàn thiện help text và examples
- Chuẩn hóa exit code/error path
- Viết test cho parser và command execution wrappers
- Add warning docs cho quyền hệ thống

**Requirements covered:** OPS-01..OPS-03

## Phase 4: v2 Enhancements

**Goal:** Nâng cấp thành tool vận hành dài hạn.

- Add watch mode
- Add JSON output
- Add safe-guards (allowlist/confirm)
- Khảo sát khả năng tái sử dụng core cho menu bar app

**Requirements covered:** SAFE-01..SAFE-02, MON-01..MON-02, PLAT-01..PLAT-02

---
*Last updated: 2026-03-01 after initialization*
