import CoreGraphics
import FlankCore
import XCTest

final class MonitorLayoutTests: XCTestCase {
    func testTripleHorizontalLayoutWithNegativeLeftCoordinate() {
        let left = DisplayDescriptor(id: 1, name: "Dell", frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080))
        let center = DisplayDescriptor(id: 2, name: "Studio", frame: CGRect(x: 0, y: 0, width: 2560, height: 1440), isPrimary: true)
        let right = DisplayDescriptor(id: 3, name: "LG", frame: CGRect(x: 2560, y: 0, width: 1920, height: 1080))

        // Deliberately unsorted input
        let layout = MonitorLayout(displays: [right, left, center])

        XCTAssertEqual(layout.count, 3)
        XCTAssertFalse(layout.isSingleMonitor)
        XCTAssertEqual(layout.displays.map(\.id), [1, 2, 3])
        XCTAssertEqual(layout.leftmostDisplay?.id, 1)
        XCTAssertEqual(layout.rightmostDisplay?.id, 3)
        XCTAssertEqual(layout.totalBounds, CGRect(x: -1920, y: 0, width: 6400, height: 1440))
    }

    func testDualMonitorLayout() {
        let macbook = DisplayDescriptor(id: 10, name: "Built-in", frame: CGRect(x: 0, y: 0, width: 1512, height: 982), isPrimary: true)
        let external = DisplayDescriptor(id: 20, name: "External", frame: CGRect(x: 1512, y: -120, width: 2560, height: 1440))

        let layout = MonitorLayout(displays: [external, macbook])

        XCTAssertEqual(layout.leftmostDisplay?.id, 10)
        XCTAssertEqual(layout.rightmostDisplay?.id, 20)
        XCTAssertEqual(layout.targetDisplay(for: .left)?.id, 10)
        XCTAssertEqual(layout.targetDisplay(for: .right)?.id, 20)
    }

    func testSingleMonitorLayoutReturnsSameDisplayForBothSides() {
        let solo = DisplayDescriptor(id: 7, name: "MacBook Pro", frame: CGRect(x: 0, y: 0, width: 1512, height: 982), isPrimary: true)
        let layout = MonitorLayout(displays: [solo])

        XCTAssertTrue(layout.isSingleMonitor)
        XCTAssertEqual(layout.leftmostDisplay?.id, 7)
        XCTAssertEqual(layout.rightmostDisplay?.id, 7)
    }

    func testTieBreakPrefersPrimaryDisplay() {
        let upper = DisplayDescriptor(id: 1, name: "Top", frame: CGRect(x: 0, y: 1080, width: 1920, height: 1080), isPrimary: false)
        let main = DisplayDescriptor(id: 2, name: "Main", frame: CGRect(x: 0, y: 0, width: 1920, height: 1080), isPrimary: true)

        let layout = MonitorLayout(displays: [upper, main])
        XCTAssertEqual(layout.leftmostDisplay?.id, 2)
        XCTAssertEqual(layout.rightmostDisplay?.id, 2)
    }

    func testNormalizedRectsPreserveOrderingInsideCanvas() {
        let left = DisplayDescriptor(id: 1, name: "L", frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080))
        let right = DisplayDescriptor(id: 2, name: "R", frame: CGRect(x: 0, y: 0, width: 1920, height: 1080))
        let layout = MonitorLayout(displays: [left, right])

        let canvas = CGSize(width: 280, height: 100)
        let lRect = layout.normalizedRect(for: left, in: canvas, padding: 14)
        let rRect = layout.normalizedRect(for: right, in: canvas, padding: 14)

        XCTAssertLessThan(lRect.minX, rRect.minX)
        XCTAssertEqual(lRect.maxX, rRect.minX, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(lRect.minX, 14 - 0.01)
        XCTAssertLessThanOrEqual(rRect.maxX, canvas.width - 14 + 0.01)
    }
}
