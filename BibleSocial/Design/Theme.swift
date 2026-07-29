import SwiftUI

/// Bible Social brand palette — deep ink navy, warm gold, and cream, from the logo.
enum Brand {
    static let navy = Color(hex: 0x12233F)
    static let navyElevated = Color(hex: 0x1B3255)   // cards / raised surfaces
    static let gold = Color(hex: 0xE0A526)
    static let cream = Color(hex: 0xF4EEDF)
    static let creamDim = Color(hex: 0xF4EEDF).opacity(0.62)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

/// A reusable dark navy background for every screen.
struct BrandBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Brand.navy.ignoresSafeArea())
            .toolbarBackground(Brand.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

extension View {
    func brandBackground() -> some View { modifier(BrandBackground()) }
}
