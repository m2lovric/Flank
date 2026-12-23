import FlankCore
import XCTest

final class MenuBarIconRendererTests: XCTestCase {
    func testTemplateIconRendersAllSideCombinations() {
        let states: [(Bool, Bool)] = [(true, true), (true, false), (false, true), (false, false)]
        for (left, right) in states {
            let image = MenuBarIconRenderer.renderTemplateIcon(leftEnabled: left, rightEnabled: right)
            XCTAssertTrue(image.isTemplate)
            XCTAssertEqual(image.size, MenuBarIconRenderer.iconSize)
            XCTAssertGreaterThan(image.representations.count, 0)
        }
    }

    func testAppIconImageRendersAtRequestedPixelSize() {
        let image = MenuBarIconRenderer.renderAppIconImage(pixelSize: 128)
        XCTAssertEqual(image.size.width, 128)
        XCTAssertEqual(image.size.height, 128)
        XCTAssertGreaterThan(image.representations.count, 0)
    }
}
