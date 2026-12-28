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
        .accessibilityLabel("Notenbahn")
        .accessibilityValue(index < score.steps.count ? "Schritt \(index + 1) von \(score.steps.count): \(score.steps[index].step.label)" : "Fertig")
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
        for number in firstBeat...lastBeat where Double(number) <= score.length {
            let inBar = (Double(number) - score.pickup).truncatingRemainder(dividingBy: Double(score.beatsPerBar))
            vertical(x(Double(number)), inBar == 0 ? .laneBar : .laneGrid, inBar == 0 ? 2 : 1)
        }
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
                layer.draw(Text("\(position.fret)").font(.label).foregroundStyle(Color.onMark), at: CGPoint(x: left, y: y(position.string)))
            }
            layer.draw(Text(item.step.label).font(.label).foregroundStyle(Color.markHeard), at: CGPoint(x: left, y: Self.header / 2))
        }

        drawHit(context, rowHeight: rowHeight, y: y)

        // Die Linie pulsiert auf jedem Schlag.
        vertical(Self.lineX, .markHeard, 3 + 5 * CGFloat(max(0, 1 - pulse * 4)))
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
        case .chord(let shape): shape.fingers[position.string]
        }
    }
}

/// Vier Punkte zum Mitzählen, der aktuelle Schlag ist groß und trägt seine Zahl.
struct BeatPulse: View {
    let beatsPerBar: Int
    let pickup: Double
    let beat: (Double) -> Double

    var body: some View {
        TimelineView(.animation) { _ in
            let position = beat(CACurrentMediaTime())
            let whole = Int((position - pickup).rounded(.down))
            let active = ((whole % beatsPerBar) + beatsPerBar) % beatsPerBar
            HStack(spacing: 8) {
                ForEach(0..<beatsPerBar, id: \.self) { number in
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
