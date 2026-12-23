import FlankCore
import Foundation
import XCTest

final class DockPlistParserTests: XCTestCase {
    func testParsesValidPersistentAppsAndDecodesSpaces() throws {
        let plist: [String: Any] = [
            "persistent-apps": [
                [
                    "tile-data": [
                        "file-label": "Safari",
                        "bundle-identifier": "com.apple.Safari",
                        "file-data": [
                            "_CFURLString": "file:///System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app/"
                        ]
                    ]
                ],
                [
                    "tile-data": [
                        "file-label": "VS Code",
                        "bundle-identifier": "com.microsoft.VSCode",
                        "file-data": [
                            "_CFURLString": "file:///Applications/Visual%20Studio%20Code.app/"
                        ]
                    ]
                ],
                // Duplicate entry should be ignored
                [
                    "tile-data": [
                        "file-label": "Safari Duplicate",
                        "bundle-identifier": "com.apple.Safari",
                        "file-data": [
                            "_CFURLString": "file:///System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app/"
                        ]
                    ]
                ],
                // Malformed entry should be skipped cleanly
                [
                    "tile-data": [:]
                ]
            ]
        ]

        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        let parsed = DockPlistParser.parse(data: data, validateExists: false)

        XCTAssertEqual(parsed.count, 2)
        XCTAssertEqual(parsed[0].name, "Safari")
        XCTAssertEqual(parsed[0].bundleIdentifier, "com.apple.Safari")
        XCTAssertEqual(parsed[1].name, "VS Code")
        XCTAssertEqual(parsed[1].url.path, "/Applications/Visual Studio Code.app")
    }

    func testReturnsEmptyArrayForCorruptOrEmptyData() {
        XCTAssertTrue(DockPlistParser.parse(data: Data(), validateExists: false).isEmpty)
        XCTAssertTrue(DockPlistParser.parse(data: Data("not a plist".utf8), validateExists: false).isEmpty)
    }

    func testFallbackLabelUsesAppBundleFilename() throws {
        let plist: [String: Any] = [
            "persistent-apps": [
                [
                    "tile-data": [
                        "file-data": [
                            "_CFURLString": "/Applications/Terminal.app"
                        ]
                    ]
                ]
            ]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
        let parsed = DockPlistParser.parse(data: data, validateExists: false)

        XCTAssertEqual(parsed.count, 1)
        XCTAssertEqual(parsed[0].name, "Terminal")
    }
}
