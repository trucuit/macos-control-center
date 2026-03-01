# macos-control-center

Tool viết bằng Swift để quan sát và kiểm soát app/process/service đang chạy trên macOS, gồm cả CLI và UI.

## Apple Silicon Focus

- Runtime tối ưu cho máy Apple chip (`arm64`): UI tải dữ liệu song song để tận dụng nhiều core.
- Build release có profile riêng cho Apple Silicon (`--triple arm64-apple-macosx13.0`).
- App bundle ưu tiên kiến trúc `arm64` qua `LSArchitecturePriority`.

## Tính năng hiện có

- Liệt kê app GUI đang chạy (`NSWorkspace`)
- Liệt kê process đang chạy (`ps -axo ...`)
- Liệt kê launch services (`launchctl list`)
- Quit app theo `bundle id` hoặc tên app
- Kill process theo PID (`SIGTERM`)
- Start/stop/restart service theo `launchctl label`
- Dashboard UI (SwiftUI) với tab `Apps`, `Processes`, `Services`
- Dashboard vận hành mới: `stats + table + inspector`
- Auto-refresh theo tab (2s-30s)
- Xác nhận thao tác nguy hiểm: `Kill`, `Force Quit`, `Stop Service`
- Thao tác trực tiếp trên UI: quit/force quit app, kill process, start/stop/restart service

## Build và chạy

```bash
cd /Users/user/Public/macos-control-center
swift build
./.build/debug/macos-control-center help
```

## Chạy UI

```bash
cd /Users/user/Public/macos-control-center
swift run macos-control-center-ui
```

Hoặc mở app bundle đã build sẵn:

```bash
open /Users/user/Public/macos-control-center/dist/MacOSControlCenter.app
```

## Build tối ưu cho Apple chip

```bash
cd /Users/user/Public/macos-control-center
./scripts/build_apple_silicon_release.sh
open /Users/user/Public/macos-control-center/dist/arm64/MacOSControlCenter.app
```

## Ví dụ sử dụng

```bash
# Danh sách app đang chạy
./.build/debug/macos-control-center list apps

# Tìm process theo từ khóa
./.build/debug/macos-control-center list processes chrome

# Danh sách service có chữ bluetooth
./.build/debug/macos-control-center list services bluetooth

# Quit app theo bundle id
./.build/debug/macos-control-center quit-app com.apple.finder

# Kill process theo PID
./.build/debug/macos-control-center kill 12345

# Stop/start/restart service
./.build/debug/macos-control-center service stop com.apple.bluetoothuserd
./.build/debug/macos-control-center service start com.apple.bluetoothuserd
./.build/debug/macos-control-center service restart com.apple.bluetoothuserd
```

## Lưu ý

- `service start/stop` chỉ thao tác được service mà user hiện tại có quyền.
- Một số system process sẽ tự chạy lại bởi `launchd`.
- Nếu muốn force quit app, dùng `quit-app <target> --force`.
