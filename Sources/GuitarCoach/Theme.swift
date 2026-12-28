import SwiftUI

/// Zentrales Color-Set. In Views nur diese Tokens verwenden.
extension Color {
    static let bg = token(0xF6F3EE, 0x181512)
    static let surface = token(0xFFFFFF, 0x24201C)
    static let fg = token(0x231C16, 0xF4EEE6)
    static let fgMuted = token(0x665A4E, 0xB8AC9E)
    static let line = token(0xD9D0C5, 0x40382F)
    static let accent = token(0x9A4A0C, 0xF0A35A)
    static let onAccent = token(0xFFFFFF, 0x231C16)
    static let success = token(0x1F6B3B, 0x74D196)
    static let warning = token(0x805300, 0xF2C14E)
    static let danger = token(0xA62B2B, 0xFF9489)

    // Das Griffbrett bleibt in beiden Modi dunkles Holz.
    static let neckWood = token(0x3B2618, 0x33211A)
    static let neckInlay = token(0x8A7462, 0x7D6858)
    static let neckFret = token(0xB9B2A8, 0xA9A299)
    static let neckNut = token(0xF1E8D8, 0xE6DCCB)
    static let neckString = token(0xE4D3B4, 0xD9C8A9)
    static let markCorrect = token(0x7FE0A0, 0x7FE0A0)
    static let markHeard = token(0xF7F2EA, 0xF7F2EA)
    // Eine Farbe je Greiffinger, dazu immer Ziffer oder Tonname. Grün bleibt „richtig“ vorbehalten.
    private static let fingers = [token(0xD0CBC4, 0xD0CBC4), token(0xFFB454, 0xFFB454), token(0xC9A0FF, 0xC9A0FF),
                                  token(0x7CC7FF, 0x7CC7FF), token(0xFF9EB5, 0xFF9EB5)]
    static func finger(_ finger: Int) -> Color { fingers[finger] }
    static let onMark = token(0x231C16, 0x231C16)

    private static func token(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let value = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(value >> 16 & 0xFF) / 255, green: CGFloat(value >> 8 & 0xFF) / 255,
                           blue: CGFloat(value & 0xFF) / 255, alpha: 1)
        })
    }
}

/// Schriftgrößen nach Rolle.
extension Font {
    static let display = Font.system(size: 72, weight: .bold, design: .rounded)
    static let headline1 = Font.system(size: 28, weight: .bold)
    static let heading = Font.system(size: 17, weight: .semibold)
    static let lead = Font.system(size: 16)
    static let bodyText = Font.system(size: 14)
    static let meta = Font.system(size: 12)
    static let label = Font.system(size: 13, weight: .semibold)
}
