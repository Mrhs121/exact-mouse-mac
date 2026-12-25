import Cocoa
import ExactMouseCore

private let appVersion = "1.0.0"

let arguments = CommandLine.arguments
if arguments.contains("--version") {
    print("ExactMouse \(appVersion)")
    exit(0)
}

if arguments.contains("--status") {
    let backend = IOKitHIDBackend()
    if let accel = backend.currentAcceleration() {
        let state = ExactMouseEngine.isAccelerationDisabled(accel) ? "disabled (1:1 raw)" : "enabled"
        print(String(format: "HIDMouseAcceleration: %.4f (%@)", accel, state))
        exit(0)
    } else {
        fputs("Failed to query HIDMouseAcceleration via IOKit.\n", stderr)
        exit(1)
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
