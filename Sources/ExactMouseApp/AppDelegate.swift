import Cocoa
import ExactMouseCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let backend = IOKitHIDBackend()
    private lazy var engine = ExactMouseEngine(backend: backend)
    private let loginItemManager = LoginItemManager()

    private var statusItem: NSStatusItem!
    private var pollTimer: Timer?

    private var statusSummaryItem: NSMenuItem!
    private var alwaysOnItem: NSMenuItem!
    private var onItem: NSMenuItem!
    private var offItem: NSMenuItem!
    private var loginItemMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        setupWorkspaceObservers()

        engine.onStateChange = { [weak self] _ in
            self?.refreshUI()
        }
        engine.start()
        refreshUI()
        rescheduleTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollTimer?.invalidate()
        pollTimer = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.toolTip = "ExactMouse"

        let menu = NSMenu()
        menu.delegate = self

        statusSummaryItem = NSMenuItem(title: "Status: Initializing...", action: nil, keyEquivalent: "")
        statusSummaryItem.isEnabled = false
        menu.addItem(statusSummaryItem)

        menu.addItem(NSMenuItem.separator())

        alwaysOnItem = NSMenuItem(
            title: AccelerationMode.alwaysOn.menuTitle,
            action: #selector(selectAlwaysOn(_:)),
            keyEquivalent: ""
        )
        alwaysOnItem.target = self
        menu.addItem(alwaysOnItem)

        onItem = NSMenuItem(
            title: AccelerationMode.on.menuTitle,
            action: #selector(selectOn(_:)),
            keyEquivalent: ""
        )
        onItem.target = self
        menu.addItem(onItem)

        offItem = NSMenuItem(
            title: AccelerationMode.off.menuTitle,
            action: #selector(selectOff(_:)),
            keyEquivalent: ""
        )
        offItem.target = self
        menu.addItem(offItem)

        menu.addItem(NSMenuItem.separator())

        loginItemMenuItem = NSMenuItem(
            title: "Start at Login",
            action: #selector(toggleLoginItem(_:)),
            keyEquivalent: ""
        )
        loginItemMenuItem.target = self
        menu.addItem(loginItemMenuItem)

        menu.addItem(NSMenuItem.separator())

        let aboutItem = NSMenuItem(title: "About ExactMouse", action: #selector(showAbout(_:)), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(title: "Quit ExactMouse", action: #selector(quitApp(_:)), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func setupWorkspaceObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(
            self,
            selector: #selector(handleWakeNotification(_:)),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        nc.addObserver(
            self,
            selector: #selector(handleWakeNotification(_:)),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }

    private func rescheduleTimer() {
        pollTimer?.invalidate()
        pollTimer = nil

        guard engine.mode == .on || engine.mode == .alwaysOn else {
            return
        }

        pollTimer = Timer.scheduledTimer(
            withTimeInterval: ExactMouseEngine.defaultPollInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.engine.poll()
            }
        }
        if let pollTimer {
            RunLoop.main.add(pollTimer, forMode: .common)
        }
    }

    private func refreshUI() {
        if let button = statusItem.button {
            button.image = StatusBarIcons.icon(for: engine.mode)
            button.toolTip = "ExactMouse — \(engine.mode.shortStatus)"
        }

        alwaysOnItem.state = (engine.mode == .alwaysOn) ? .on : .off
        onItem.state = (engine.mode == .on) ? .on : .off
        offItem.state = (engine.mode == .off) ? .on : .off
        loginItemMenuItem.state = loginItemManager.isEnabled ? .on : .off

        if let observed = engine.lastObservedAcceleration {
            if ExactMouseEngine.isAccelerationDisabled(observed) {
                statusSummaryItem.title = "Acceleration: Disabled (1:1 Raw)"
            } else {
                statusSummaryItem.title = String(format: "Acceleration: System (%.3f)", observed)
            }
        } else {
            statusSummaryItem.title = "Acceleration: Unavailable"
        }
    }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        engine.poll()
        refreshUI()
    }

    // MARK: - Actions

    @objc private func selectAlwaysOn(_ sender: Any?) {
        engine.selectMode(.alwaysOn)
        rescheduleTimer()
    }

    @objc private func selectOn(_ sender: Any?) {
        engine.selectMode(.on)
        rescheduleTimer()
    }

    @objc private func selectOff(_ sender: Any?) {
        engine.selectMode(.off)
        rescheduleTimer()
    }

    @objc private func toggleLoginItem(_ sender: Any?) {
        let targetState = !loginItemManager.isEnabled
        do {
            try loginItemManager.setEnabled(targetState)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Unable to Update Login Item"
            alert.informativeText = "Make sure ExactMouse.app is installed in /Applications, then try again.\n\nDetails: \(error.localizedDescription)"
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
        refreshUI()
    }

    @objc private func handleWakeNotification(_ notification: Notification) {
        engine.handleSystemWake()
    }

    @objc private func showAbout(_ sender: Any?) {
        NSApp.activate(ignoringOtherApps: true)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let credits = NSAttributedString(
            string: "Native Apple Silicon menu bar utility to disable macOS mouse acceleration (1:1 raw input).\n\nInspired by SteelSeries ExactMouse Tool.",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        )
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "ExactMouse",
            .applicationVersion: version,
            .version: "",
            .credits: credits
        ])
    }

    @objc private func quitApp(_ sender: Any?) {
        NSApp.terminate(self)
    }
}
