import Combine
import CoreGraphics
import Foundation

public struct SideConfiguration: Equatable, Codable, Sendable {
    public var isEnabled: Bool
    public var autoHide: Bool

    public init(isEnabled: Bool = true, autoHide: Bool = true) {
        self.isEnabled = isEnabled
        self.autoHide = autoHide
    }
}

public final class FlankSettings: ObservableObject {
    private enum Keys {
        static let leftEnabled = "flank.left.isEnabled"
        static let leftAutoHide = "flank.left.autoHide"
        static let rightEnabled = "flank.right.isEnabled"
        static let rightAutoHide = "flank.right.autoHide"
        static let iconSize = "flank.shared.iconSize"
        static let magnificationEnabled = "flank.shared.magnificationEnabled"
        static let revealDelayMs = "flank.shared.revealDelayMs"
        static let hideGraceDelayMs = "flank.shared.hideGraceDelayMs"
    }

    public static let iconSizeRange: ClosedRange<CGFloat> = 32...60
    public static let revealDelayRange: ClosedRange<Double> = 0...400
    public static let hideGraceRange: ClosedRange<Double> = 100...800

    private let defaults: UserDefaults

    @Published public var left: SideConfiguration {
        didSet {
            defaults.set(left.isEnabled, forKey: Keys.leftEnabled)
            defaults.set(left.autoHide, forKey: Keys.leftAutoHide)
        }
    }

    @Published public var right: SideConfiguration {
        didSet {
            defaults.set(right.isEnabled, forKey: Keys.rightEnabled)
            defaults.set(right.autoHide, forKey: Keys.rightAutoHide)
        }
    }

    @Published public var iconSize: CGFloat {
        didSet {
            let clamped = min(max(iconSize, Self.iconSizeRange.lowerBound), Self.iconSizeRange.upperBound)
            if clamped != iconSize {
                iconSize = clamped
                return
            }
            defaults.set(Double(iconSize), forKey: Keys.iconSize)
        }
    }

    @Published public var magnificationEnabled: Bool {
        didSet {
            defaults.set(magnificationEnabled, forKey: Keys.magnificationEnabled)
        }
    }

    @Published public var revealDelayMs: Double {
        didSet {
            let clamped = min(max(revealDelayMs, Self.revealDelayRange.lowerBound), Self.revealDelayRange.upperBound)
            if clamped != revealDelayMs {
                revealDelayMs = clamped
                return
            }
            defaults.set(revealDelayMs, forKey: Keys.revealDelayMs)
        }
    }

    @Published public var hideGraceDelayMs: Double {
        didSet {
            let clamped = min(max(hideGraceDelayMs, Self.hideGraceRange.lowerBound), Self.hideGraceRange.upperBound)
            if clamped != hideGraceDelayMs {
                hideGraceDelayMs = clamped
                return
            }
            defaults.set(hideGraceDelayMs, forKey: Keys.hideGraceDelayMs)
        }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let leftEnabled = defaults.object(forKey: Keys.leftEnabled) as? Bool ?? true
        let leftAutoHide = defaults.object(forKey: Keys.leftAutoHide) as? Bool ?? true
        let rightEnabled = defaults.object(forKey: Keys.rightEnabled) as? Bool ?? true
        let rightAutoHide = defaults.object(forKey: Keys.rightAutoHide) as? Bool ?? true

        let storedIconSize = defaults.object(forKey: Keys.iconSize) as? Double ?? 44
        let storedMagnification = defaults.object(forKey: Keys.magnificationEnabled) as? Bool ?? true
        let storedRevealDelay = defaults.object(forKey: Keys.revealDelayMs) as? Double ?? 100
        let storedHideGrace = defaults.object(forKey: Keys.hideGraceDelayMs) as? Double ?? 250

        self.left = SideConfiguration(isEnabled: leftEnabled, autoHide: leftAutoHide)
        self.right = SideConfiguration(isEnabled: rightEnabled, autoHide: rightAutoHide)
        self.iconSize = CGFloat(min(max(storedIconSize, Double(Self.iconSizeRange.lowerBound)), Double(Self.iconSizeRange.upperBound)))
        self.magnificationEnabled = storedMagnification
        self.revealDelayMs = min(max(storedRevealDelay, Self.revealDelayRange.lowerBound), Self.revealDelayRange.upperBound)
        self.hideGraceDelayMs = min(max(storedHideGrace, Self.hideGraceRange.lowerBound), Self.hideGraceRange.upperBound)
    }

    public func configuration(for side: DockSide) -> SideConfiguration {
        switch side {
        case .left: return left
        case .right: return right
        }
    }

    public func toggleEnabled(for side: DockSide) {
        switch side {
        case .left: left.isEnabled.toggle()
        case .right: right.isEnabled.toggle()
        }
    }

    public func setEnabled(_ enabled: Bool, for side: DockSide) {
        switch side {
        case .left: left.isEnabled = enabled
        case .right: right.isEnabled = enabled
        }
    }

    public func setAutoHide(_ autoHide: Bool, for side: DockSide) {
        switch side {
        case .left: left.autoHide = autoHide
        case .right: right.autoHide = autoHide
        }
    }
}
