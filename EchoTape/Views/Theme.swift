import SwiftUI

enum EchoTheme {
    // Warm Analog Cassette Studio Palette
    static let espresso = Color(hex: 0x181615)
    static let espressoDeep = Color(hex: 0x12100F)
    static let studioCard = Color(hex: 0x23201E)
    static let studioCardElevated = Color(hex: 0x2C2724)
    static let walnutBorder = Color(hex: 0x3A332E)

    static let parchment = Color(hex: 0xFBF7F0)
    static let parchmentWarm = Color(hex: 0xF3EADB)
    static let parchmentInk = Color(hex: 0x211C18)
    static let parchmentSubtle = Color(hex: 0x6D635B)

    static let creamInk = Color(hex: 0xF7F1E7)
    static let stoneMuted = Color(hex: 0xA89E93)
    static let stoneDim = Color(hex: 0x7A7168)

    static let amber = Color(hex: 0xE07A2F)
    static let sage = Color(hex: 0x4D9078)
    static let coral = Color(hex: 0xD95D5D)
    static let lavender = Color(hex: 0x7E6BC4)
    static let gold = Color(hex: 0xE5B25D)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: 0x1B1816),
                Color(hex: 0x151312),
                Color(hex: 0x1C1714)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var amberGlowGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0xE07A2F), Color(hex: 0xC85D2A)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

struct AnalogSurfaceModifier: ViewModifier {
    var cornerRadius: CGFloat = 20
    var highlightColor: Color = EchoTheme.walnutBorder

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(EchoTheme.studioCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(highlightColor.opacity(0.75), lineWidth: 1)
            )
    }
}

extension View {
    func analogSurface(cornerRadius: CGFloat = 20, highlight: Color = EchoTheme.walnutBorder) -> some View {
        modifier(AnalogSurfaceModifier(cornerRadius: cornerRadius, highlightColor: highlight))
    }
}
