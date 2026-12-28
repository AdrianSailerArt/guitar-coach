import GuitarCore
import SwiftUI

struct FretboardMark: Equatable {
    enum Kind { case target, upcoming, correct, heard }

    let position: FretPosition
    let kind: Kind
    let label: String
    /// Bestimmt die Farbe, 0 = leere Saite.
    var finger = 0
}

/// Der Gitarrenhals aus Sicht des Spielers: hohe E-Saite oben, wie in Tabulaturen.
struct FretboardView: View {
    let marks: [FretboardMark]
    var mutedStrings: Set<Int> = []
    var leftHanded = false
    let summary: String

    private let labelWidth: CGFloat = 58
    private let openWidth: CGFloat = 40
    private let numberHeight: CGFloat = 22

    var body: some View {
        Canvas { context, size in draw(context, size) }
            .accessibilityElement()
            .accessibilityLabel("Griffbrett")
            .accessibilityValue(summary)
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize) {
        let nut = labelWidth + openWidth
        let neckHeight = size.height - numberHeight
        // Spiegelt nur Positionen, die Beschriftung bleibt lesbar.
        let mirror = { (x: CGFloat) in leftHanded ? size.width - x : x }
        // Bundabstände wie bei einer echten Mensur, etwas gestaucht, damit hohe Bünde lesbar bleiben.
        let scale = { (fret: Int) in 1 - pow(2, -Double(fret) / 24) }
        let fretX = { (fret: Int) in nut + (size.width - nut - 8) * scale(fret) / scale(Guitar.fretCount) }
        let centerX = { (fret: Int) in fret == 0 ? nut - openWidth / 2 : (fretX(fret - 1) + fretX(fret)) / 2 }
        let stringY = { (string: Int) in neckHeight * (CGFloat(5 - string) + 0.5) / 6 }
        let text = { (value: String, font: Font, color: Color, point: CGPoint) in
            context.draw(Text(value).font(font).foregroundStyle(color), at: point)
        }
        let line = { (from: CGPoint, to: CGPoint, color: Color, width: CGFloat) in
            context.stroke(Path { $0.move(to: from); $0.addLine(to: to) }, with: .color(color), lineWidth: width)
        }

        let neckLeft = min(mirror(nut), mirror(size.width - 8))
        context.fill(Path(roundedRect: CGRect(x: neckLeft, y: 0, width: size.width - 8 - nut, height: neckHeight), cornerRadius: 4),
                     with: .color(.neckWood))

        for fret in [3, 5, 7, 9, 12, 15] {
            for offset in fret == 12 ? [-1.0, 1.0] : [0.0] {
                let center = CGPoint(x: mirror(centerX(fret)), y: neckHeight / 2 + offset * neckHeight / 3)
                context.fill(Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)), with: .color(.neckInlay))
            }
        }
        for fret in 0...Guitar.fretCount {
            let x = mirror(fretX(fret))
            line(CGPoint(x: x, y: 0), CGPoint(x: x, y: neckHeight), fret == 0 ? .neckNut : .neckFret, fret == 0 ? 7 : 2)
            if fret > 0 { text("\(fret)", .meta, .fgMuted, CGPoint(x: mirror(centerX(fret)), y: size.height - numberHeight / 2 + 2)) }
        }
        for string in Guitar.openStrings.indices {
            let y = stringY(string)
            line(CGPoint(x: mirror(nut), y: y), CGPoint(x: mirror(size.width - 8), y: y), .neckString, 1 + CGFloat(5 - string) * 0.55)
            text(Guitar.stringNames[string], .meta, .fg, CGPoint(x: mirror(labelWidth / 2), y: y))
            if mutedStrings.contains(string) { text("×", .headline1, .danger, CGPoint(x: mirror(centerX(0)), y: y)) }
        }

        for mark in marks {
            let center = CGPoint(x: mirror(centerX(mark.position.fret)), y: stringY(mark.position.string))
            let radius = min(neckHeight / 13, 16) * (mark.kind == .upcoming ? 0.75 : 1)
            let circle = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            switch mark.kind {
            case .target, .correct:
                context.fill(circle, with: .color(mark.kind == .target ? .finger(mark.finger) : .markCorrect))
                context.stroke(circle, with: .color(.onMark), lineWidth: 1.5)
                text(mark.label, .label, .onMark, center)
            case .upcoming:
                context.fill(circle, with: .color(.neckWood))
                context.stroke(circle, with: .color(.finger(mark.finger)), lineWidth: 1.5)
                text(mark.label, .meta, .finger(mark.finger), center)
            case .heard:
                context.fill(circle, with: .color(.neckWood))
                context.stroke(circle, with: .color(.markHeard), style: StrokeStyle(lineWidth: 2.5, dash: [4, 3]))
                text(mark.label, .meta, .markHeard, center)
            }
        }
    }
}
