import CoreGraphics
import FlankCore
import XCTest

final class DockPanelPositionerTests: XCTestCase {
    private func makeItems(count: Int) -> [DockItem] {
        (0..<count).map { idx in
            DockItem(id: "app:\(idx)", kind: .application, name: "App \(idx)")
        }
    }

    func testLeftAndRightVisibleAndHiddenFramesHugOuterEdges() {
        let display = DisplayDescriptor(
            id: 1,
            name: "Studio",
            frame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
            visibleFrame: CGRect(x: 0, y: 0, width: 2560, height: 1410)
        )
        let items = makeItems(count: 6)

        let leftGeo = DockPanelPositioner.computeGeometry(for: .left, display: display, items: items, preferredIconSize: 44)
        let rightGeo = DockPanelPositioner.computeGeometry(for: .right, display: display, items: items, preferredIconSize: 44)

        // Left visible window hugs minX; hidden moves fully off to the left
        XCTAssertEqual(leftGeo.visibleFrame.minX, display.frame.minX)
        XCTAssertLessThan(leftGeo.hiddenFrame.minX, leftGeo.visibleFrame.minX)
        XCTAssertEqual(leftGeo.triggerFrame.minX, display.frame.minX)
        XCTAssertEqual(leftGeo.triggerFrame.width, DockPanelPositioner.triggerWidth)

        // Right visible window hugs maxX; hidden moves fully off to the right
        XCTAssertEqual(rightGeo.visibleFrame.maxX, display.frame.maxX)
        XCTAssertGreaterThan(rightGeo.hiddenFrame.maxX, rightGeo.visibleFrame.maxX)
        XCTAssertEqual(rightGeo.triggerFrame.maxX, display.frame.maxX)
        XCTAssertEqual(rightGeo.triggerFrame.width, DockPanelPositioner.triggerWidth)

        // Centered vertically in visibleFrame
        XCTAssertEqual(leftGeo.visibleFrame.midY, display.visibleFrame.midY, accuracy: 1.0)
        XCTAssertEqual(rightGeo.visibleFrame.midY, display.visibleFrame.midY, accuracy: 1.0)
    }

    func testDownscalesIconsWhenDisplayIsTooShort() {
        let shortDisplay = DisplayDescriptor(
            id: 2,
            name: "Compact",
            frame: CGRect(x: 0, y: 0, width: 1280, height: 600),
            visibleFrame: CGRect(x: 0, y: 0, width: 1280, height: 570)
        )
        let manyItems = makeItems(count: 14)

        let geo = DockPanelPositioner.computeGeometry(for: .left, display: shortDisplay, items: manyItems, preferredIconSize: 52)

        XCTAssertLessThan(geo.metrics.effectiveIconSize, 52)
        XCTAssertGreaterThanOrEqual(geo.metrics.effectiveIconSize, DockPanelPositioner.minIconSize)
        XCTAssertLessThanOrEqual(geo.visibleFrame.height, shortDisplay.visibleFrame.height)
    }

    func testEnablesScrollingWhenMinimumIconSizeStillOverflows() {
        let tinyDisplay = DisplayDescriptor(
            id: 3,
            name: "Tiny",
            frame: CGRect(x: 0, y: 0, width: 1024, height: 420),
            visibleFrame: CGRect(x: 0, y: 0, width: 1024, height: 400)
        )
        let hugeList = makeItems(count: 30)

        let geo = DockPanelPositioner.computeGeometry(for: .right, display: tinyDisplay, items: hugeList, preferredIconSize: 44)

        XCTAssertEqual(geo.metrics.effectiveIconSize, DockPanelPositioner.minIconSize)
        XCTAssertTrue(geo.metrics.needsScrolling)
    }
}
