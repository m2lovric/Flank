import FlankCore
import Foundation
import XCTest

final class DockItemsBuilderTests: XCTestCase {
    func testMergesFinderPinnedRunningAndTrashWithoutDuplicates() {
        let pinned = [
            PinnedDockApp(name: "Finder", url: DockItemsBuilder.finderURL, bundleIdentifier: DockItemsBuilder.finderBundleID),
            PinnedDockApp(name: "Safari", url: URL(fileURLWithPath: "/Applications/Safari.app"), bundleIdentifier: "com.apple.Safari"),
            PinnedDockApp(name: "Flank", url: URL(fileURLWithPath: "/Applications/Flank.app"), bundleIdentifier: "io.github.flank.app"),
            PinnedDockApp(name: "Mail", url: URL(fileURLWithPath: "/System/Applications/Mail.app"), bundleIdentifier: "com.apple.mail")
        ]

        let running = [
            RunningAppInfo(bundleIdentifier: "com.apple.Safari", name: "Safari", bundleURL: URL(fileURLWithPath: "/Applications/Safari.app"), isActive: true),
            RunningAppInfo(bundleIdentifier: "io.github.flank.app", name: "Flank", bundleURL: URL(fileURLWithPath: "/Applications/Flank.app")),
            RunningAppInfo(bundleIdentifier: "com.apple.Terminal", name: "Terminal", bundleURL: URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app"))
        ]

        let items = DockItemsBuilder.build(
            pinnedApps: pinned,
            runningApps: running,
            selfBundleIdentifier: "io.github.flank.app",
            isTrashFull: true
        )

        // Expected: Finder, Safari (running+active), Mail, sep:running, Terminal (running), sep:trash, Trash (full)
        XCTAssertEqual(items.count, 7)
        XCTAssertEqual(items[0].kind, .finder)
        XCTAssertEqual(items[1].name, "Safari")
        XCTAssertTrue(items[1].isRunning)
        XCTAssertTrue(items[1].isActive)
        XCTAssertTrue(items[1].isPinned)
        XCTAssertEqual(items[2].name, "Mail")
        XCTAssertFalse(items[2].isRunning)
        XCTAssertEqual(items[3].kind, .separator)
        XCTAssertEqual(items[4].name, "Terminal")
        XCTAssertTrue(items[4].isRunning)
        XCTAssertFalse(items[4].isPinned)
        XCTAssertEqual(items[5].kind, .separator)
        XCTAssertEqual(items[6].kind, .trash)
        XCTAssertTrue(items[6].isTrashFull)
    }

    func testOmitsRunningSeparatorWhenAllRunningAppsArePinned() {
        let pinned = [
            PinnedDockApp(name: "Safari", url: URL(fileURLWithPath: "/Applications/Safari.app"), bundleIdentifier: "com.apple.Safari")
        ]
        let running = [
            RunningAppInfo(bundleIdentifier: "com.apple.Safari", name: "Safari", bundleURL: URL(fileURLWithPath: "/Applications/Safari.app"))
        ]

        let items = DockItemsBuilder.build(pinnedApps: pinned, runningApps: running)
        XCTAssertEqual(items.filter { $0.kind == .separator }.count, 1) // Only Trash separator
        XCTAssertEqual(items.last?.kind, .trash)
    }
}
