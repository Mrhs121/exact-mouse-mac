import Foundation

/// Core state machine controlling macOS mouse acceleration, persistence, and guard checks.
public final class ExactMouseEngine {
    public static let disabledAccelerationValue: Double = -1.0
    public static let fallbackOriginalAcceleration: Double = 0.6875
    public static let defaultPollInterval: TimeInterval = 5.0

    public enum DefaultsKey {
        public static let mode = "accMode"
        public static let originalAcceleration = "originalAccelerationValue"
    }

    private let backend: HIDAccelerationBackend
    private let defaults: UserDefaults

    public private(set) var mode: AccelerationMode = .alwaysOn
    public private(set) var originalAcceleration: Double
    public private(set) var lastObservedAcceleration: Double?
    public private(set) var isFirstLaunch: Bool = false

    /// Invoked whenever the mode or observed acceleration changes.
    public var onStateChange: ((ExactMouseEngine) -> Void)?

    public init(backend: HIDAccelerationBackend, defaults: UserDefaults = .standard) {
        self.backend = backend
        self.defaults = defaults

        if defaults.object(forKey: DefaultsKey.originalAcceleration) != nil {
            let stored = defaults.double(forKey: DefaultsKey.originalAcceleration)
            self.originalAcceleration = Self.isValidOriginalAcceleration(stored)
                ? stored
                : Self.fallbackOriginalAcceleration
        } else {
            self.originalAcceleration = Self.fallbackOriginalAcceleration
        }
    }

    /// Returns true if a HID acceleration reading represents disabled acceleration
    /// (either `-1.0` via signed IOFixed or legacy `65535.0` from unsigned conversion).
    public static func isAccelerationDisabled(_ value: Double) -> Bool {
        return value < 0.0 || abs(value - 65535.0) < 0.01
    }

    public static func isValidOriginalAcceleration(_ value: Double) -> Bool {
        return value.isFinite && value >= 0.0 && !isAccelerationDisabled(value)
    }

    /// Initializes the engine on app launch, reading current HID state and applying saved or default mode.
    public func start() {
        let current = backend.currentAcceleration()
        lastObservedAcceleration = current

        let savedRawMode = defaults.integer(forKey: DefaultsKey.mode)
        if let savedMode = AccelerationMode(rawValue: savedRawMode) {
            isFirstLaunch = false
            if defaults.object(forKey: DefaultsKey.originalAcceleration) == nil {
                saveOriginalAcceleration(resolveInitialOriginalAcceleration(currentHID: current))
            }
            selectMode(savedMode)
        } else {
            isFirstLaunch = true
            saveOriginalAcceleration(resolveInitialOriginalAcceleration(currentHID: current))
            selectMode(.alwaysOn)
        }
    }

    /// Switches to a new operating mode, updates HID state, and persists the preference.
    public func selectMode(_ newMode: AccelerationMode) {
        let currentBeforeChange = backend.currentAcceleration()

        // When turning acceleration off from a positive system speed, remember the latest speed.
        if newMode != .off,
           let current = currentBeforeChange,
           Self.isValidOriginalAcceleration(current) {
            saveOriginalAcceleration(current)
        }

        mode = newMode
        defaults.set(newMode.rawValue, forKey: DefaultsKey.mode)

        switch newMode {
        case .off:
            backend.setAcceleration(originalAcceleration)
        case .on, .alwaysOn:
            backend.setAcceleration(Self.disabledAccelerationValue)
        }

        lastObservedAcceleration = backend.currentAcceleration()
        onStateChange?(self)
    }

    /// Periodic guard check (intended to be called every `defaultPollInterval` seconds).
    public func poll() {
        let current = backend.currentAcceleration()
        lastObservedAcceleration = current

        switch mode {
        case .off:
            if let current, Self.isValidOriginalAcceleration(current) {
                saveOriginalAcceleration(current)
            }
            onStateChange?(self)

        case .on:
            guard let current else { return }
            if !Self.isAccelerationDisabled(current) {
                // User changed tracking speed externally (e.g., System Settings):
                // save the new speed and gracefully yield to Off mode.
                if Self.isValidOriginalAcceleration(current) {
                    saveOriginalAcceleration(current)
                }
                mode = .off
                defaults.set(mode.rawValue, forKey: DefaultsKey.mode)
                onStateChange?(self)
            }

        case .alwaysOn:
            if current == nil || !Self.isAccelerationDisabled(current!) {
                backend.setAcceleration(Self.disabledAccelerationValue)
                lastObservedAcceleration = backend.currentAcceleration()
                onStateChange?(self)
            }
        }
    }

    /// Immediately re-enforces disabled acceleration after macOS wakes from sleep or display sleep.
    public func handleSystemWake() {
        switch mode {
        case .alwaysOn:
            backend.setAcceleration(Self.disabledAccelerationValue)
            lastObservedAcceleration = backend.currentAcceleration()
            onStateChange?(self)
        case .on:
            poll()
        case .off:
            lastObservedAcceleration = backend.currentAcceleration()
            onStateChange?(self)
        }
    }

    private func resolveInitialOriginalAcceleration(currentHID: Double?) -> Double {
        if let currentHID, Self.isValidOriginalAcceleration(currentHID) {
            return currentHID
        }
        if let systemScaling = backend.globalSystemMouseScaling(),
           Self.isValidOriginalAcceleration(systemScaling) {
            return systemScaling
        }
        return Self.fallbackOriginalAcceleration
    }

    private func saveOriginalAcceleration(_ value: Double) {
        originalAcceleration = value
        defaults.set(value, forKey: DefaultsKey.originalAcceleration)
    }
}
