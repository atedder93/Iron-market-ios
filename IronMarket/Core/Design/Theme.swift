import SwiftUI

enum Theme {
    static let background = Color(red: 0.96, green: 0.95, blue: 0.93)
    static let surface = Color.white
    static let ink = Color(red: 0.12, green: 0.13, blue: 0.15)
    static let secondaryInk = Color(red: 0.38, green: 0.39, blue: 0.42)
    static let line = Color(red: 0.86, green: 0.84, blue: 0.80)
    static let accent = Color(red: 0.706, green: 0.325, blue: 0.165)
    static let steel = Color(red: 0.24, green: 0.29, blue: 0.34)
    static let chipFill = Color(red: 0.93, green: 0.91, blue: 0.88)

    static let cardRadius: CGFloat = 14
    static let gridSpacing: CGFloat = 12
}

extension View {
    func ironScreenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}
