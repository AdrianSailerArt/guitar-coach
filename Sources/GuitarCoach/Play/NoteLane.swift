import GuitarCore
import QuartzCore
import SwiftUI

/// Sechs Saiten, auf denen die Noten im Takt von rechts zur Spiellinie laufen. Hohe E-Saite oben wie auf dem Hals.
struct NoteLane: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let score: Score
    let results: [PlaySession.Result?]
    let index: Int
    var lastHit: PlaySession.Hit?
    /// Position in Schlägen zum Zeitpunkt der Anzeigeuhr.
    let beat: (Double) -> Double

    private static let beatWidth: CGFloat = 120
    private static let lineX: CGFloat = 220
    private static let header: CGFloat = 28

    var body: some View {
        TimelineView(.animation) { _ in
            let exact = beat(CACurrentMediaTime())
            // Ohne Gleiten: in halben Schlägen weiterspringen.
            let shown = reduceMotion ? (exact * 2).rounded(.down) / 2 : exact
            Canvas { context, size in draw(context, size, shown, pulse: exact - exact.rounded(.down)) }
        }
        .background(Color.bg)
        .clipped()
        .accessibilityElement()
        .accessibilityLabel(tr("Notenbahn", "Note lane"))
        .accessibilityValue(index < score.steps.count ? "\(tr("Schritt \(index + 1) von", "Step \(index + 1) of")) \(score.steps.count): \(score.steps[index].step.label)" : tr("Fertig", "Done"))
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize, _ beat: Double, pulse: Double) {
        let rowHeight = (size.height - Self.header - 8) / 6
        let y = { (string: Int) in Self.header + (CGFloat(5 - string) + 0.5) * rowHeight }
        let x = { (position: Double) in Self.lineX + CGFloat(position - beat) * Self.beatWidth }
        let vertical = { (at: CGFloat, color: Color, width: CGFloat) in
            context.stroke(Path { $0.move(to: CGPoint(x: at, y: Self.header)); $0.addLine(to: CGPoint(x: at, y: size.height)) },
                           with: .color(color), lineWidth: width)
        }

        let firstBeat = Int((beat - Double(Self.lineX / Self.beatWidth)).rounded(.down))
        let lastBeat = Int((beat + Double((size.width - Self.lineX) / Self.beatWidth)).rounded(.up))
        for number in firstBeat...lastBeat where Double(number) <= score.length { vertical(x(Double(number)), .laneGrid, 1) }
        for bar in score.bars + [score.length] where bar >= Double(firstBeat) && bar <= Double(lastBeat) { vertical(x(bar), .laneBar, 2) }
        for string in 0..<6 {
            context.stroke(Path { $0.move(to: CGPoint(x: 0, y: y(string))); $0.addLine(to: CGPoint(x: size.width, y: y(string))) },
                           with: .color(.laneBar), lineWidth: 1 + CGFloat(5 - string) * 0.3)
        }

        for (number, item) in score.steps.enumerated() {
            let left = x(item.start)
            let width = max(rowHeight * 0.86, CGFloat(item.beats) * Self.beatWidth - 6)
            guard left + width > 0, left < size.width else { continue }
            let result = number < results.count ? results[number] : nil
            let isSkipped = number < results.count && result == nil
            var layer = context
            layer.opacity = isSkipped ? 0.3 : (number < index ? 0.75 : 1)
            for position in item.step.positions {
                let height = rowHeight * 0.86
                let rect = CGRect(x: left - height / 2, y: y(position.string) - height / 2, width: width, height: height)
                let pill = Path(roundedRect: rect, cornerRadius: height / 2)
                layer.fill(pill, with: .color(result?.timing == .exact ? .markCorrect : .finger(finger(item.step, position))))
                if number == index { layer.stroke(pill, with: .color(.markHeard), lineWidth: 2) }
                layer.draw(Text("\(position.fret)" + (item.step.isBend ? item.step.technique?.mark ?? "" : "")).font(.label).foregroundStyle(Color.onMark),
                           at: CGPoint(x: item.step.isBend ? left - 5 : left, y: y(position.string)), anchor: item.step.isBend ? .leading : .center)
            }
            if number > 0, let technique = item.step.technique, technique.isBound, !item.step.isBend,
               let from = score.steps[number - 1].step.positions.first, let to = item.step.positions.first {
                drawBow(layer, technique, from: CGPoint(x: x(score.steps[number - 1].start), y: y(from.string)),
                        to: CGPoint(x: left, y: y(to.string)), rowHeight: rowHeight)
            }
            let label = item.step.technique == .palmMute ? "\(item.step.label) P.M." : item.step.label
            layer.draw(Text(label).font(.label).foregroundStyle(Color.markHeard), at: CGPoint(x: left, y: Self.header / 2))
        }

        drawHit(context, rowHeight: rowHeight, y: y)

        // Die Linie pulsiert auf jedem Schlag.
        vertical(Self.lineX, .markHeard, 3 + 5 * CGFloat(max(0, 1 - pulse * 4)))
    }

    /// Verbindet gebundene Töne wie in Tabulaturen: Bogen für Hammer-on und Pull-off, Linie für den Slide.
    private func drawBow(_ context: GraphicsContext, _ technique: Technique, from: CGPoint, to: CGPoint, rowHeight: CGFloat) {
        let edge = from.y - rowHeight * 0.46
        let middle = CGPoint(x: (from.x + to.x) / 2, y: edge - rowHeight * (technique == .slide ? 0.1 : 0.45))
        let path = Path {
            $0.move(to: CGPoint(x: from.x, y: edge))
            if technique == .slide {
                $0.addLine(to: CGPoint(x: to.x, y: edge))
            } else {
                $0.addQuadCurve(to: CGPoint(x: to.x, y: edge), control: CGPoint(x: middle.x, y: edge - rowHeight * 0.9))
            }
        }
        context.stroke(path, with: .color(.markHeard), lineWidth: 2)
        let badge = CGRect(x: middle.x - 9, y: middle.y - 9, width: 18, height: 18)
        context.fill(Path(ellipseIn: badge), with: .color(.markHeard))
        context.draw(Text(technique.mark).font(.meta.bold()).foregroundStyle(Color.onMark), at: middle)
    }

    /// Ringe an der Spiellinie, grün bei genau, gelb bei zu früh oder zu spät.
    private func drawHit(_ context: GraphicsContext, rowHeight: CGFloat, y: (Int) -> CGFloat) {
        guard !reduceMotion, let lastHit, score.steps.indices.contains(lastHit.index) else { return }
        let age = (CACurrentMediaTime() - lastHit.time) / 0.5
        guard (0..<1).contains(age) else { return }
        let color: Color = lastHit.timing == .exact ? .success : .warning
        for position in score.steps[lastHit.index].step.positions {
            let radius = rowHeight * (0.5 + 1.6 * age)
            let ring = Path(ellipseIn: CGRect(x: Self.lineX - radius, y: y(position.string) - radius, width: radius * 2, height: radius * 2))
            context.fill(ring, with: .color(color.opacity(0.3 * (1 - age))))
            context.stroke(ring, with: .color(color.opacity(1 - age)), lineWidth: 3)
        }
    }

    private func finger(_ step: PracticeStep, _ position: FretPosition) -> Int {
        switch step {
        case .note(let note): note.finger
        case .chord(let shape), .strum(let shape, _): shape.fingers[position.string]
        }
    }
}

/// Punkte zum Mitzählen, der aktuelle Schlag ist groß und trägt seine Zahl.
struct BeatPulse: View {
    /// Aktueller Schlag und Schläge im Takt zur Anzeigezeit.
    let count: (Double) -> (active: Int, total: Int)

    var body: some View {
        TimelineView(.animation) { _ in
            let (active, total) = count(CACurrentMediaTime())
            HStack(spacing: 8) {
                ForEach(0..<total, id: \.self) { number in
                    Text("\(number + 1)")
                        .font(.label)
                        .foregroundStyle(number == active ? Color.onAccent : .fgMuted)
                        .frame(width: 28, height: 28)
                        .background(number == active ? Color.accent : .surface, in: .circle)
                        .overlay { Circle().strokeBorder(Color.line) }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
