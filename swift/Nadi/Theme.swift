import SwiftUI

/// Brand colours from BRAND.md, plus the surfaces of the dark app.
enum Theme {
    static let ink = Color(hex: 0x111418)
    static let paper = Color(hex: 0xF6F4EF)
    /// Water, lightened so a thin line stays legible on Ink.
    static let waterOnInk = Color(hex: 0x4FB3C8)
    static let muted = Color(hex: 0xC9CCD0)
    static let secondary = Color(hex: 0xD3D8DE)
    static let mutedOnPaper = Color(hex: 0x4F565E)
    static let hairline = paper.opacity(0.22)
    static let divider = paper.opacity(0.10)
    static let card = paper.opacity(0.075)
    static let cardBorder = paper.opacity(0.06)
    static let sheet = Color(hex: 0x1A222C)
    static let lowBattery = Color(hex: 0xF29A5C)
    static let good = Color(hex: 0x46B894)
    static let destructive = Color(hex: 0xF2857C)

    /// Zone 0 (rest) to zone 5.
    static let zones: [Color] = [0x737B84, 0xB5C9D8, 0x3F9BD0, 0x46B894, 0xF8A65A, 0xF7631B].map(Color.init(hex:))

    static func zone(_ index: Int) -> Color {
        zones[min(max(index, 0), zones.count - 1)]
    }

    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The one background of the app: near-black with soft colour at three corners.
struct AuroraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x131A22), Color(hex: 0x0C1015)], startPoint: .top, endPoint: .bottom)
            glow(Theme.waterOnInk.opacity(0.30), at: UnitPoint(x: 0.12, y: 0), radius: 380)
            glow(Theme.zone(3).opacity(0.08), at: UnitPoint(x: 1, y: 0.26), radius: 330)
            glow(Theme.lowBattery.opacity(0.09), at: UnitPoint(x: 0.8, y: 1.04), radius: 380)
        }
        .ignoresSafeArea()
    }

    private func glow(_ color: Color, at center: UnitPoint, radius: CGFloat) -> some View {
        RadialGradient(colors: [color, .clear], center: center, startRadius: 0, endRadius: radius)
    }
}
