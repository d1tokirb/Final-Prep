import SwiftUI
import UIKit

enum Theme {
    static let accent = Color.accentColor

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
    }

    static func color(_ status: ProblemStatus) -> Color {
        switch status {
        case .right: dynamic(light: rgb(22, 128, 74), dark: rgb(72, 199, 130))
        case .shaky: dynamic(light: rgb(184, 112, 0), dark: rgb(245, 178, 60))
        case .wrong: dynamic(light: rgb(196, 40, 48), dark: rgb(255, 105, 105))
        }
    }

    /// Warm paper tone behind content so the white canvases read as sheets.
    static let backdrop = dynamic(light: rgb(244, 242, 236), dark: rgb(18, 19, 22))
    static let surface = dynamic(light: .white, dark: rgb(30, 31, 36))
    static let rule = dynamic(light: rgb(222, 219, 210), dark: rgb(52, 54, 60))
    static let mutedInk = dynamic(light: rgb(98, 96, 90), dark: rgb(160, 162, 170))

    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static let eyebrow = Font.system(size: 12, weight: .semibold).width(.expanded)
    static let timerFont = Font.system(size: 44, weight: .medium, design: .rounded).monospacedDigit()

    static let corner: CGFloat = 10
    static let minTap: CGFloat = 48
}

extension View {
    /// A flat sheet with a hairline border, the app's basic surface.
    func sheetSurface(padding: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
    }

    func eyebrowStyle() -> some View {
        self.font(Theme.eyebrow).textCase(.uppercase).foregroundStyle(Theme.mutedInk).kerning(0.8)
    }
}
