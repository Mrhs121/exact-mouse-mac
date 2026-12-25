import Foundation

/// Operating mode for ExactMouse.
///
/// Raw values intentionally match the classic ExactMouse numbering:
/// - `1`: Off (system acceleration curve enabled)
/// - `2`: On (disable acceleration; yield if system settings change it)
/// - `3`: Always On (disable acceleration and actively guard against resets)
public enum AccelerationMode: Int, CaseIterable, Sendable {
    case off = 1
    case on = 2
    case alwaysOn = 3

    public var menuTitle: String {
        switch self {
        case .alwaysOn:
            return "ExactMouse: Always On"
        case .on:
            return "ExactMouse: On"
        case .off:
            return "ExactMouse: Off"
        }
    }

    public var shortStatus: String {
        switch self {
        case .alwaysOn:
            return "Always On (1:1 Raw)"
        case .on:
            return "On (1:1 Raw)"
        case .off:
            return "Off (System Acceleration)"
        }
    }
}
