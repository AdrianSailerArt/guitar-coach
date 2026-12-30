import GuitarCore
import QuartzCore
import SwiftUI

struct FretboardMark: Equatable, Identifiable {
    enum Kind { case target, upcoming, correct, heard }

    /// Gleiche id = gleicher Finger: Beim Griffwechsel gleitet der Punkt zur neuen Stelle.
    let id: String
    let position: FretPosition
    let kind: Kind
    let label: String
    /// Bestimmt die Farbe, 0 = leere Saite.
    var finger = 0
}

/// Der Gitarrenhals aus Sicht des Spielers, über die ganze Breite.
struct FretboardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let marks: [FretboardMark]
    var mutedStrings: Set<Int> = []
    var fretCount = Guitar.fretCount
    var leftHanded = false
    /// Klingende Saiten und ihre Stärke 0…1.
    var ringing: Set<FretPosition> = []
    var loudness = 0.0
    let summary: String

    var body: some View {
        GeometryReader { proxy in
            let layout = NeckLayout(size: proxy.size, fretCount: fretCount, leftHanded: leftHanded)
            ZStack(alignment: .topLeading) {
                NeckBoard(layout: layout, stringNames: Guitar.stringNames, mutedStrings: mutedStrings)
                NeckStrings(layout: layout, ringing: ringing, loudness: reduceMotion ? 0 : loudness)
                ForEach(marks.filter { $0.position.fret <= fretCount }) { mark in
                    MarkView(mark: mark, radius: min(layout.rowHeight * 0.44, 23)).position(layout.point(mark.position))
                }
            }
            .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.15), value: marks)
        }
        .clipped()
        .accessibilityElement()
        .accessibilityLabel(tr("Griffbrett", "Fretboard"))
        .accessibilityValue(summary)
    }
}

private struct NeckBoard: View {
    let layout: NeckLayout
    /// Übergeben statt beim Zeichnen gelesen, sonst bemerkt SwiftUI den Sprachwechsel nicht.
    let stringNames: [String]
    let mutedStrings: Set<Int>

    var body: some View {
        Canvas { context, size in
            let left = min(layout.mirror(NeckLayout.nut), layout.mirror(size.width))
            let board = CGRect(x: left, y: 0, width: size.width - NeckLayout.nut, height: layout.boardHeight)
            context.fill(Path(board), with: .linearGradient(Gradient(colors: [.neckTop, .neckBottom]),
                                                             startPoint: .zero, endPoint: CGPoint(x: 0, y: board.height)))

            for fret in [3, 5, 7, 9, 12, 15] where fret <= layout.fretCount {
                for offset in fret == 12 ? [-1.0, 1.0] : [0.0] {
                    let center = CGPoint(x: layout.mirror(layout.centerX(fret)), y: layout.boardHeight / 2 + offset * layout.rowHeight * 2)
                    context.fill(Path(ellipseIn: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16)), with: .color(.neckInlay))
                }
            }
            for fret in 0...layout.fretCount {
                let x = layout.mirror(layout.fretX(fret))
                let width: CGFloat = fret == 0 ? 9 : 5
                let wire = CGRect(x: x - width / 2, y: 0, width: width, height: layout.boardHeight)
                // Heller Grat in der Mitte lässt den Bunddraht rund wirken.
                let colors: [Color] = fret == 0 ? [.neckNut, .neckNut] : [.neckBottom, .neckFret, .neckNut, .neckFret, .neckBottom]
                context.fill(Path(wire), with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: wire.minX, y: 0),
                                                               endPoint: CGPoint(x: wire.maxX, y: 0)))
                if fret > 0 {
                    context.draw(Text("\(fret)").font(.meta).foregroundStyle(Color.fgMuted),
                                 at: CGPoint(x: layout.mirror(layout.centerX(fret)), y: size.height - NeckLayout.numberHeight / 2))
                }
            }
            for string in 0..<6 {
                context.draw(Text(stringNames[string]).font(.meta).foregroundStyle(Color.fgMuted),
                             at: CGPoint(x: layout.mirror(36), y: layout.y(string)))
                if mutedStrings.contains(string) {
                    context.draw(Text("×").font(.headline1).foregroundStyle(Color.danger), at: layout.point(FretPosition(string, 0)))
                }
            }
        }
    }
}

private struct NeckStrings: View {
    let layout: NeckLayout
    let ringing: Set<FretPosition>
    let loudness: Double

    var body: some View {
        // Steht still, solange nichts klingt.
        TimelineView(.animation(paused: ringing.isEmpty || loudness < 0.02)) { _ in
            let time = CACurrentMediaTime()
            Canvas { context, size in
                for string in 0..<6 {
                    let sounding = ringing.first { $0.string == string }
                    let y = layout.y(string)
                    let width = layout.thickness(string)
                    let start = sounding.map { layout.fretX($0.fret) } ?? NeckLayout.nut
                    let swing = sounding == nil ? 0 : CGFloat(loudness) * layout.rowHeight * 0.2

                    let path = Path { path in
                        path.move(to: CGPoint(x: layout.mirror(NeckLayout.nut), y: y))
                        path.addLine(to: CGPoint(x: layout.mirror(start), y: y))
                        guard swing > 0.3 else {
                            path.addLine(to: CGPoint(x: layout.mirror(size.width), y: y))
                            return
                        }
                        // Der Steg liegt weit rechts außerhalb, sichtbar ist nur der vordere Teil der Schwingung.
                        let length = (size.width - start) * 1.5
                        let phase = sin(time * (34 + Double(string) * 5))
                        for x in stride(from: start, through: size.width, by: 8) {
                            let shape = sin(.pi * (x - start) / length)
                            path.addLine(to: CGPoint(x: layout.mirror(x), y: y + shape * swing * phase))
                        }
                    }
                    context.stroke(path.offsetBy(dx: 0, dy: 4), with: .color(.bg.opacity(0.6)), lineWidth: width)
                    if swing > 0.3 { context.stroke(path, with: .color(.fg.opacity(0.25)), lineWidth: width + swing) }
                    context.stroke(path, with: .color(string < 4 ? .stringWound : .stringPlain), lineWidth: width)
                    context.stroke(path.offsetBy(dx: 0, dy: -width * 0.25), with: .color(.fg.opacity(0.45)), lineWidth: width * 0.25)
                }
            }
        }
    }
}

private struct MarkView: View {
    let mark: FretboardMark
    let radius: CGFloat

    var body: some View {
        let color: Color = switch mark.kind {
        case .correct: .markCorrect
        case .heard: .markHeard
        case .target, .upcoming: .finger(mark.finger)
        }
        let isFilled = mark.kind == .target || mark.kind == .correct
        ZStack {
            if isFilled {
                Circle().fill(RadialGradient(colors: [color.opacity(0.5), color.opacity(0)], center: .center,
                                             startRadius: radius * 0.7, endRadius: radius * 1.9))
                    .frame(width: radius * 3.8, height: radius * 3.8)
                Circle().fill(color).frame(width: radius * 2, height: radius * 2)
            } else {
                Circle().fill(Color.bg).frame(width: radius * 1.7, height: radius * 1.7)
                Circle().strokeBorder(color, style: StrokeStyle(lineWidth: 2.5, dash: mark.kind == .heard ? [5, 4] : []))
                    .frame(width: radius * 1.7, height: radius * 1.7)
            }
            Text(mark.label).font(isFilled ? .mark : .label).foregroundStyle(isFilled ? Color.onMark : color)
                .minimumScaleFactor(0.5).lineLimit(1).frame(width: radius * 1.7)
        }
        .frame(width: radius * 2, height: radius * 2)
    }
}
