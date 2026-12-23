import AppKit
import Combine
import FlankCore
import Foundation

@MainActor
final class DisplayManager: ObservableObject {
    @Published private(set) var layout: MonitorLayout

    private var observer: NSObjectProtocol?

    init() {
        self.layout = Self.readCurrentLayout()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func refresh() {
        let updated = Self.readCurrentLayout()
        if updated != layout {
            layout = updated
        }
    }

    static func readCurrentLayout() -> MonitorLayout {
        let mainScreenID = screenID(for: NSScreen.main)
        let displays = NSScreen.screens.enumerated().map { index, screen -> DisplayDescriptor in
            let id = screenID(for: screen) ?? UInt32(index + 1)
            let isPrimary = (screen.frame.origin == .zero) || (mainScreenID != nil && id == mainScreenID && NSScreen.screens.count == 1)
            return DisplayDescriptor(
                id: id,
                name: screen.localizedName,
                frame: screen.frame,
                visibleFrame: screen.visibleFrame,
                isPrimary: isPrimary,
                backingScaleFactor: screen.backingScaleFactor
            )
        }
        return MonitorLayout(displays: displays)
    }

    private static func screenID(for screen: NSScreen?) -> UInt32? {
        guard
            let number = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        else {
            return nil
        }
        return number.uint32Value
    }
}
