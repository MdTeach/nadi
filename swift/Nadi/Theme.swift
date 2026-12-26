import SwiftUI

/// Brand colours from BRAND.md.
enum Theme {
    static let ink = Color(red: 0x11 / 255, green: 0x14 / 255, blue: 0x18 / 255)
    static let paper = Color(red: 0xF6 / 255, green: 0xF4 / 255, blue: 0xEF / 255)
    /// Water, lightened so a thin line stays legible on Ink.
    static let waterOnInk = Color(red: 0x4F / 255, green: 0xB3 / 255, blue: 0xC8 / 255)
    static let muted = Color(red: 0xC9 / 255, green: 0xCC / 255, blue: 0xD0 / 255)
    static let mutedOnPaper = Color(red: 0x4F / 255, green: 0x56 / 255, blue: 0x5E / 255)
    static let hairline = paper.opacity(0.22)
}
