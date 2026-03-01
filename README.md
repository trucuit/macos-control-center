# macOS Control Center

Tool quản lý tiến trình macOS — quan sát và kiểm soát app, process, service đang chạy. Hỗ trợ cả CLI và UI.

## 📋 Tính năng

- Liệt kê tất cả process đang chạy
- Tìm kiếm process theo tên/PID
- Kill/restart process
- Giám sát CPU & Memory usage
- Giao diện CLI + native macOS UI

## 🛠️ Công nghệ

- **Language:** Swift
- **Framework:** AppKit
- **Build:** Swift Package Manager

## ⚙️ Cài đặt

### Yêu cầu

- macOS 13.0+
- Xcode 14+ hoặc Swift CLI

### 1. Clone & build

```bash
git clone https://github.com/trucuit/macos-control-center.git
cd macos-control-center
swift build
```

### 2. Chạy ứng dụng

```bash
swift run
```

## 📁 Cấu trúc

```
macos-control-center/
├── Sources/       # Swift source code
├── Assets/        # App icons & resources
├── scripts/       # Build & install scripts
├── dist/          # Distribution builds
└── Package.swift  # SPM manifest
```

## 🔒 Bảo mật

Ứng dụng yêu cầu quyền quản lý process. Không cần API key hay credentials.

## 📄 License

All rights reserved.

## 👤 Author

**trung truc** — [GitHub](https://github.com/trucuit)
