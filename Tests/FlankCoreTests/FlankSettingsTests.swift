import FlankCore
import Foundation
import XCTest

final class FlankSettingsTests: XCTestCase {
    private let suiteName = "io.github.flank.tests.settings"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testDefaultsEnableBothSidesInAutoHideMode() {
        let settings = FlankSettings(defaults: defaults)
        XCTAssertTrue(settings.left.isEnabled)
        XCTAssertTrue(settings.left.autoHide)
        XCTAssertTrue(settings.right.isEnabled)
        XCTAssertTrue(settings.right.autoHide)
        XCTAssertEqual(settings.iconSize, 44)
        XCTAssertTrue(settings.magnificationEnabled)
        XCTAssertEqual(settings.revealDelayMs, 100)
    }

    func testIndependentPersistenceRoundTrip() {
        let settings = FlankSettings(defaults: defaults)
        settings.setEnabled(false, for: .left)
        settings.setAutoHide(false, for: .right)
        settings.iconSize = 52
        settings.magnificationEnabled = false
        settings.revealDelayMs = 225

        let reloaded = FlankSettings(defaults: defaults)
        XCTAssertFalse(reloaded.left.isEnabled)
        XCTAssertTrue(reloaded.left.autoHide)
        XCTAssertTrue(reloaded.right.isEnabled)
        XCTAssertFalse(reloaded.right.autoHide)
        XCTAssertEqual(reloaded.iconSize, 52)
        XCTAssertFalse(reloaded.magnificationEnabled)
        XCTAssertEqual(reloaded.revealDelayMs, 225)
    }

    func testClampsNumericRanges() {
        let settings = FlankSettings(defaults: defaults)
        settings.iconSize = 120
        XCTAssertEqual(settings.iconSize, FlankSettings.iconSizeRange.upperBound)
        settings.iconSize = 10
        XCTAssertEqual(settings.iconSize, FlankSettings.iconSizeRange.lowerBound)

        settings.revealDelayMs = 999
        XCTAssertEqual(settings.revealDelayMs, FlankSettings.revealDelayRange.upperBound)
        settings.revealDelayMs = -50
        XCTAssertEqual(settings.revealDelayMs, FlankSettings.revealDelayRange.lowerBound)
    }
}
