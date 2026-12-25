import CIOHIDBridge
import Foundation

/// Abstraction over IOKit HID mouse acceleration APIs for testability.
public protocol HIDAccelerationBackend: AnyObject {
    func currentAcceleration() -> Double?
    @discardableResult
    func setAcceleration(_ value: Double) -> Bool
    func globalSystemMouseScaling() -> Double?
}

/// Live IOKit backend backed by IOHIDGetParameter / IOHIDSetParameter with exact signed 16.16 IOFixed values.
public final class IOKitHIDBackend: HIDAccelerationBackend {
    private var connection: OpaquePointer?

    public init() {
        self.connection = em_hid_open()
    }

    deinit {
        if let conn = connection {
            em_hid_close(conn)
            connection = nil
        }
    }

    private func ensureConnection() -> OpaquePointer? {
        if connection == nil {
            connection = em_hid_open()
        }
        return connection
    }

    private func resetConnection() {
        if let conn = connection {
            em_hid_close(conn)
            connection = nil
        }
        connection = em_hid_open()
    }

    public func currentAcceleration() -> Double? {
        guard let conn = ensureConnection() else {
            return nil
        }
        var value: Double = 0.0
        if em_hid_get_mouse_acceleration(conn, &value) {
            return value
        }
        resetConnection()
        guard let retriedConn = connection,
              em_hid_get_mouse_acceleration(retriedConn, &value) else {
            return nil
        }
        return value
    }

    @discardableResult
    public func setAcceleration(_ value: Double) -> Bool {
        guard let conn = ensureConnection() else {
            return false
        }
        if em_hid_set_mouse_acceleration(conn, value) {
            return true
        }
        resetConnection()
        guard let retriedConn = connection else {
            return false
        }
        return em_hid_set_mouse_acceleration(retriedConn, value)
    }

    public func globalSystemMouseScaling() -> Double? {
        guard let globalDomain = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain) else {
            return nil
        }
        if let number = globalDomain["com.apple.mouse.scaling"] as? NSNumber {
            return number.doubleValue
        }
        return nil
    }
}
