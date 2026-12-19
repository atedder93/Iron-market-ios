import SwiftUI
import UIKit

enum Theme {
    /// Deep industrial maroon in light mode; brighter maroon in dark mode for contrast.
    static let accent = Color.adaptive(light: 0x7B1E2B, dark: 0xC43E4F)
    static let accentPressed = Color.adaptive(light: 0x641824, dark: 0xD45A68)

    /// Rich gunmetal used for structure, badges, and dark-mode cards.
    static let gunmetal = Color.adaptive(light: 0x2B3036, dark: 0x2B3036)
    static let gunmetalRaised = Color.adaptive(light: 0x383F47, dark: 0x383F47)

    /// Cool steel-grey surfaces and borders in light mode.
    static let background = Color.adaptive(light: 0xF2F4F6, dark: 0x1F2328)
    static let surface = Color.adaptive(light: 0xFFFFFF, dark: 0x383F47)
    static let secondarySurface = Color.adaptive(light: 0xF2F4F6, dark: 0x2B3036)
    static let chipFill = Color.adaptive(light: 0xE4E7EB, dark: 0x2B3036)
    static let line = Color.adaptive(light: 0xE4E7EB, dark: 0x4A525B)

    static let ink = Color.adaptive(light: 0x1C2024, dark: 0xF2F4F6)
    static let secondaryInk = Color.adaptive(light: 0x5C656E, dark: 0xC5CDD4)
    static let onAccent = Color.white
    static let onGunmetal = Color.adaptive(light: 0xF2F4F6, dark: 0xF2F4F6)

    static let steel = gunmetal

    static let cardRadius: CGFloat = 14
    static let gridSpacing: CGFloat = 12
}

extension Color {
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    func ironScreenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}
