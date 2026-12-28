import SwiftUI

/// Zentrales Color-Set für die Richtung „Fokus“: immer schwarz, Farbe nur, wo sie etwas bedeutet.
/// In Views nur diese Tokens verwenden.
extension Color {
    static let bg = token(0x000000)
    static let surface = token(0x161616)
    static let fg = token(0xFFFFFF)
    static let fgMuted = token(0xA8A8A8)
    static let line = token(0x3A3A3A)
    static let accent = token(0xFFFFFF)
    static let onAccent = token(0x000000)
    static let success = token(0x7FE0A0)
    static let warning = token(0xF2C14E)
    static let danger = token(0xFF9489)

    static let neckTop = token(0x1D1A18)
    static let neckBottom = token(0x0B0A09)
    static let neckInlay = token(0x4A4641)
    static let neckFret = token(0x6E6A65)
    static let neckNut = token(0xF1EDE6)
    static let stringPlain = token(0xDADDE0)
    static let stringWound = token(0xC79F6B)
    static let laneGrid = token(0x2A2A2A)
    static let laneBar = token(0x5C5C5C)
    static let markCorrect = token(0x7FE0A0)
    static let markHeard = token(0xFFFFFF)
    // Eine Farbe je Greiffinger, dazu immer Ziffer oder Tonname. Grün bleibt „richtig“ vorbehalten.
    private static let fingers = [token(0xD0CBC4), token(0xFFB454), token(0xC9A0FF), token(0x7CC7FF), token(0xFF9EB5)]
    static func finger(_ finger: Int) -> Color { fingers[finger] }
    static let onMark = token(0x1A1512)

    private static func token(_ value: UInt32) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

/// Schriftgrößen nach Rolle. Groß genug, um sie mit der Gitarre in der Hand zu lesen.
extension Font {
    static let hero = Font.system(size: 128, weight: .bold, design: .rounded)
    static let display = Font.system(size: 56, weight: .bold, design: .rounded)
    static let headline1 = Font.system(size: 30, weight: .bold)
    static let feedback = Font.system(size: 24, weight: .semibold)
    static let next = Font.system(size: 22, weight: .medium)
    static let heading = Font.system(size: 17, weight: .semibold)
    static let lead = Font.system(size: 17)
    static let bodyText = Font.system(size: 15)
    static let meta = Font.system(size: 13)
    static let label = Font.system(size: 14, weight: .semibold)
    static let mark = Font.system(size: 19, weight: .bold, design: .rounded)
}
