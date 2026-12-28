import GuitarCore
import SwiftUI

/// Rechnet Saite und Bund in Punkte um. Hohe E-Saite oben, der Hals läuft rechts aus dem Bild.
struct NeckLayout {
    let size: CGSize
    let fretCount: Int
    let leftHanded: Bool

    static let nut: CGFloat = 132
    static let numberHeight: CGFloat = 26

    var boardHeight: CGFloat { size.height - Self.numberHeight }
    var rowHeight: CGFloat { boardHeight / 6 }

    /// Spiegelt nur Positionen, die Beschriftung bleibt lesbar.
    func mirror(_ x: CGFloat) -> CGFloat { leftHanded ? size.width - x : x }

    func fretX(_ fret: Int) -> CGFloat {
        // Abstände wie bei einer echten Mensur, etwas gestaucht, damit hohe Bünde lesbar bleiben.
        let scale = { (fret: Double) in 1 - pow(2, -fret / 24) }
        return Self.nut + (size.width - Self.nut) * scale(Double(fret)) / scale(Double(fretCount) + 0.35)
    }

    func centerX(_ fret: Int) -> CGFloat { fret == 0 ? Self.nut - 36 : (fretX(fret - 1) + fretX(fret)) / 2 }
    func y(_ string: Int) -> CGFloat { rowHeight * (CGFloat(5 - string) + 0.5) }
    func point(_ position: FretPosition) -> CGPoint { CGPoint(x: mirror(centerX(position.fret)), y: y(position.string)) }
    func thickness(_ string: Int) -> CGFloat { 1.6 + CGFloat(5 - string) * 0.75 }
}
