# exact-mouse-mac

A lightweight native **Apple Silicon (arm64)** macOS menu bar utility to disable mouse acceleration (1:1 raw linear input), inspired by the classic 2010 **SteelSeries ExactMouse Tool**.

轻量级 **Apple Silicon (arm64)** 原生 macOS 菜单栏工具，一键彻底关闭鼠标加速度（1:1 线性输入），致敬并替代经典的老版 **SteelSeries ExactMouse Tool**（原版仅支持 x86_64 / i386 / PPC）。

---

## Features / 特性

- **Native Apple Silicon (`arm64`)** — Built with Swift, AppKit, IOKit, and ServiceManagement; zero third-party dependencies, minimal memory footprint, no Rosetta 2 required.
- **Three Modes** (matching classic ExactMouse behavior):
  - **Always On** *(Green icon)*: Disables mouse acceleration (`-1.0` / `0xFFFF0000`) and actively guards against resets via a 5-second timer **and** macOS sleep/wake notifications (`NSWorkspace.didWakeNotification` / `screensDidWakeNotification`).
  - **On** *(Amber icon)*: Disables mouse acceleration and automatically yields back to **Off** if you manually adjust mouse speed in System Settings.
  - **Off** *(Red icon)*: Restores your saved system mouse acceleration value.
- **Modern Login Item** — Uses macOS 13+ `SMAppService.mainApp` instead of deprecated `LSSharedFileList` APIs.
- **Fixes Classic Bugs & ARM64 IOKit Pitfall**:
  - Eliminates `NXEventHandle` leaks by reusing and cleanly closing the IOKit connection.
  - Solves the Apple Silicon `IOHIDSetAccelerationWithKey(..., -1.0)` saturation bug (see technical note below).
  - Gracefully detects your true system tracking speed (`com.apple.mouse.scaling`) even if you first launch ExactMouse while acceleration is already disabled.

---

## Technical Note: Why `IOHIDSetParameter` Instead of `IOHIDSetAccelerationWithKey`?

If you naively call Apple's `IOHIDSetAccelerationWithKey(handle, CFSTR(kIOHIDMouseAccelerationType), -1.0)` in an **arm64** binary on macOS:

- Under **x86_64** (including Rosetta 2), converting `-1.0 * 65536.0` (`-65536.0`) to a 32-bit unsigned integer wraps to `0xFFFF0000` (signed 16.16 `IOFixed` `-1.0`), which disables acceleration.
- Under **arm64**, float-to-unsigned conversion (`fcvtzu`) **saturates negative numbers to `0` (`0x00000000`)**, silently setting mouse acceleration to `0.0` (the slowest acceleration curve) instead of disabling it!

`exact-mouse-mac` writes and reads the exact signed 32-bit 16.16 fixed-point `IOFixed` value (`-65536` / `0xFFFF0000`) directly via `IOHIDSetParameter` / `IOHIDGetParameter`, ensuring identical 1:1 raw behavior on both Apple Silicon and Intel Macs.

---

## Requirements / 系统要求

- macOS 13.0 (Ventura) or later
- Xcode / Swift 5.9+ (to build from source)

---

## Build & Install / 编译与安装

```bash
# Run unit tests
make test

# Build native ExactMouse.app in ./build/ExactMouse.app
make app

# Or build a Universal Binary (arm64 + x86_64)
make universal

# Package a compressed .dmg installer in ./dist/
make dmg ARCH=universal VERSION=1.0.0

# Install to /Applications/ExactMouse.app
make install
```

### Automated Releases (GitHub Actions)

- Every push to `main` (and manual **workflow_dispatch**) runs `swift test`, builds a Universal (`arm64` + `x86_64`) `ExactMouse.app`, and uploads the `.dmg` + `.sha256` as workflow artifacts.
- Pushing a version tag (e.g. `git tag v1.0.0 && git push origin v1.0.0`) automatically publishes a GitHub Release with the Universal `.dmg` and checksum attached.

### CLI Helpers

The binary inside `ExactMouse.app/Contents/MacOS/ExactMouse` also supports quick diagnostics:

```bash
./build/ExactMouse.app/Contents/MacOS/ExactMouse --version
./build/ExactMouse.app/Contents/MacOS/ExactMouse --status
```

---

## Comparison with macOS Sonoma 14+ Native Pointer Acceleration Toggle

Since macOS Sonoma 14, Apple added **System Settings → Mouse → Advanced → Pointer Acceleration** (`com.apple.mouse.linear`).

- **macOS Native Toggle**: Removes the acceleration curve while still scaling linearly by the System Settings "Tracking Speed" slider.
- **exact-mouse-mac (`HIDMouseAcceleration = -1.0`)**: Bypasses macOS pointer scaling completely for strict **1:1 raw hardware DPI** input, with instant menu bar switching and wake-up enforcement.

---

## License

[MIT](LICENSE)
