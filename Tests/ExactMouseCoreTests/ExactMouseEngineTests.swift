import Foundation
import XCTest
@testable import ExactMouseCore

final class MockHIDBackend: HIDAccelerationBackend {
    var acceleration: Double?
    var globalScaling: Double?
    var setHistory: [Double] = []

    init(acceleration: Double? = 0.875, globalScaling: Double? = 0.875) {
        self.acceleration = acceleration
        self.globalScaling = globalScaling
    }

    func currentAcceleration() -> Double? {
        return acceleration
    }

    @discardableResult
    func setAcceleration(_ value: Double) -> Bool {
        setHistory.append(value)
        acceleration = value
        return true
    }

    func globalSystemMouseScaling() -> Double? {
        return globalScaling
    }
}

final class ExactMouseEngineTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ExactMouseEngineTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testFirstLaunchDefaultsToAlwaysOnAndSavesOriginalAcceleration() {
        let backend = MockHIDBackend(acceleration: 0.875)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)

        engine.start()

        XCTAssertTrue(engine.isFirstLaunch)
        XCTAssertEqual(engine.mode, .alwaysOn)
        XCTAssertEqual(engine.originalAcceleration, 0.875, accuracy: 0.0001)
        XCTAssertEqual(backend.acceleration, -1.0)
        XCTAssertEqual(defaults.integer(forKey: ExactMouseEngine.DefaultsKey.mode), AccelerationMode.alwaysOn.rawValue)
        XCTAssertEqual(defaults.double(forKey: ExactMouseEngine.DefaultsKey.originalAcceleration), 0.875, accuracy: 0.0001)
    }

    func testFirstLaunchWhenAlreadyDisabledFallsBackToGlobalSystemScaling() {
        let backend = MockHIDBackend(acceleration: -1.0, globalScaling: 1.5)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)

        engine.start()

        XCTAssertEqual(engine.mode, .alwaysOn)
        XCTAssertEqual(engine.originalAcceleration, 1.5, accuracy: 0.0001)
        XCTAssertEqual(backend.acceleration, -1.0)

        engine.selectMode(.off)
        XCTAssertEqual(backend.acceleration, 1.5)
    }

    func testFirstLaunchWithLegacy65535ValueFallsBackCleanly() {
        let backend = MockHIDBackend(acceleration: 65535.0, globalScaling: nil)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)

        engine.start()

        XCTAssertEqual(engine.originalAcceleration, ExactMouseEngine.fallbackOriginalAcceleration, accuracy: 0.0001)
    }

    func testSwitchToOffRestoresOriginalAndUpdatesOnExternalChange() {
        let backend = MockHIDBackend(acceleration: 0.875)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)
        engine.start()

        engine.selectMode(.off)
        XCTAssertEqual(engine.mode, .off)
        XCTAssertEqual(backend.acceleration, 0.875)

        // User changes tracking speed in System Settings while ExactMouse is Off
        backend.acceleration = 2.0
        engine.selectMode(.on)
        XCTAssertEqual(engine.originalAcceleration, 2.0, accuracy: 0.0001)
        XCTAssertEqual(backend.acceleration, -1.0)

        // Switching Off again restores the updated speed (2.0)
        engine.selectMode(.off)
        XCTAssertEqual(backend.acceleration, 2.0)
    }

    func testOnModeYieldsToExternalSystemSettingsChange() {
        let backend = MockHIDBackend(acceleration: 0.875)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)
        engine.start()

        engine.selectMode(.on)
        XCTAssertEqual(backend.acceleration, -1.0)

        // While disabled, poll keeps .on active
        engine.poll()
        XCTAssertEqual(engine.mode, .on)

        // External change from System Settings
        backend.acceleration = 1.25
        engine.poll()
        XCTAssertEqual(engine.mode, .off)
        XCTAssertEqual(engine.originalAcceleration, 1.25, accuracy: 0.0001)
    }

    func testAlwaysOnModeReEnforcesDisabledAccelerationOnPollAndWake() {
        let backend = MockHIDBackend(acceleration: 0.875)
        let engine = ExactMouseEngine(backend: backend, defaults: defaults)
        engine.start()
        XCTAssertEqual(engine.mode, .alwaysOn)
        XCTAssertEqual(backend.acceleration, -1.0)

        // Simulate macOS or a game resetting mouse acceleration
        backend.acceleration = 0.6875
        engine.poll()
        XCTAssertEqual(engine.mode, .alwaysOn)
        XCTAssertEqual(backend.acceleration, -1.0)

        // Simulate sleep/wake reset
        backend.acceleration = 0.875
        engine.handleSystemWake()
        XCTAssertEqual(engine.mode, .alwaysOn)
        XCTAssertEqual(backend.acceleration, -1.0)
    }

    func testPersistenceAcrossRestarts() {
        let backend = MockHIDBackend(acceleration: 1.0)
        let engine1 = ExactMouseEngine(backend: backend, defaults: defaults)
        engine1.start()
        engine1.selectMode(.off)

        let engine2 = ExactMouseEngine(backend: backend, defaults: defaults)
        engine2.start()
        XCTAssertFalse(engine2.isFirstLaunch)
        XCTAssertEqual(engine2.mode, .off)
        XCTAssertEqual(engine2.originalAcceleration, 1.0, accuracy: 0.0001)
    }

    func testDisabledAccelerationDetection() {
        XCTAssertTrue(ExactMouseEngine.isAccelerationDisabled(-1.0))
        XCTAssertTrue(ExactMouseEngine.isAccelerationDisabled(-0.0001))
        XCTAssertTrue(ExactMouseEngine.isAccelerationDisabled(65535.0))
        XCTAssertFalse(ExactMouseEngine.isAccelerationDisabled(0.0))
        XCTAssertFalse(ExactMouseEngine.isAccelerationDisabled(0.6875))
        XCTAssertFalse(ExactMouseEngine.isAccelerationDisabled(3.0))
    }
}
