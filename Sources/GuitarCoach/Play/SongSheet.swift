import GuitarCore
import QuartzCore
import SwiftUI

/// Liedblatt: die aktuelle Zeile groß, die nächste klein darunter. Jede zeigt Akkorde, den Verlauf der Melodie und die Silben.
/// Eine Linie wandert im Takt durch die Zeile. Angeschlagen wird, wenn sie einen Akkordnamen erreicht.
struct SongSheet: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let song: SingAlong
    let results: [PlaySession.Result?]
    let index: Int
    /// Position in Schlägen zum Zeitpunkt der Anzeigeuhr, negativ vor dem Start.
    let beat: (Double) -> Double

    private static let margin: CGFloat = 36

    var body: some View {
        // Außerhalb der Zeichenfläche gelesen, sonst bemerkt SwiftUI den Sprachwechsel nicht.
        let text = Lyrics.syllables(for: song)
        let spoken = index < song.score.steps.count ? song.score.steps[index] : nil
        TimelineView(.animation) { _ in
            let exact = beat(CACurrentMediaTime())
            // Ohne Gleiten: in halben Schlägen weiterspringen.
            let shown = reduceMotion ? (exact * 2).rounded(.down) / 2 : exact
            Canvas { context, size in
                let current = song.phraseIndex(at: exact)
                let split = size.height * 0.62
                draw(context, in: CGRect(x: Self.margin, y: 0, width: size.width - 2 * Self.margin, height: split - 12), line: current, text: text, beat: shown, isCurrent: true)
                if current + 1 < song.phrases.count {
                    context.fill(Path(CGRect(x: Self.margin, y: split - 4, width: size.width - 2 * Self.margin, height: 1)), with: .color(.line))
                    draw(context, in: CGRect(x: Self.margin, y: split + 4, width: size.width - 2 * Self.margin, height: size.height - split - 4),
                         line: current + 1, text: text, beat: shown, isCurrent: false)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(tr("Liedblatt", "Song sheet"))
        .accessibilityValue(spoken.map { step in
            let line = song.phraseIndex(at: step.start)
            return tr("Zeile \(line + 1) von \(song.phrases.count), Akkord \(step.step.label)", "Line \(line + 1) of \(song.phrases.count), chord \(step.step.label)")
                + (text.map { ": " + Self.sentence($0[line]) } ?? "")
        } ?? tr("Fertig", "Done"))
    }

    private static func sentence(_ syllables: [String]) -> String {
        syllables.filter { !$0.isEmpty }.map { $0.hasSuffix("-") ? String($0.dropLast()) : $0 + " " }.joined()
    }

    private func draw(_ context: GraphicsContext, in area: CGRect, line: Int, text: [[String]]?, beat: Double, isCurrent: Bool) {
        let phrase = song.phrases[line]
        let x = { (position: Double) in area.minX + CGFloat((position - phrase.start) / (phrase.end - phrase.start)) * area.width }
        let chordY = area.minY + (isCurrent ? 16 : 11)
        let textHeight: CGFloat = text == nil ? 0 : isCurrent ? 34 : 24
        let top = chordY + (isCurrent ? 24 : 16)
        let bottom = area.maxY - textHeight - 6

        for bar in song.score.bars where bar >= phrase.start && bar < phrase.end {
            context.stroke(Path { $0.move(to: CGPoint(x: x(bar), y: top)); $0.addLine(to: CGPoint(x: x(bar), y: bottom + 6)) }, with: .color(.laneBar), lineWidth: 1)
        }

        let midis = phrase.tones.map(\.midi)
        let low = midis.min() ?? 0, span = CGFloat(max(1, (midis.max() ?? 0) - low))
        let thickness: CGFloat = isCurrent ? 12 : 7
        for tone in phrase.tones {
            let isSounding = isCurrent && beat >= tone.start && beat < tone.start + tone.beats
            let height = isSounding ? thickness + 6 : thickness
            let y = bottom - thickness / 2 - CGFloat(tone.midi - low) / span * max(0, bottom - top - thickness - 4)
            let pill = CGRect(x: x(tone.start), y: y - height / 2, width: max(6, x(tone.start + tone.beats) - x(tone.start) - 4), height: height)
            let isOver = isCurrent && beat >= tone.start + tone.beats
            context.fill(Path(roundedRect: pill, cornerRadius: height / 2), with: .color(isSounding ? .markHeard : isOver ? .line : .fgMuted))
        }

        for (number, item) in song.score.steps.enumerated() where item.start >= phrase.start && item.start < phrase.end {
            drawChord(context, item.step.label, number: number, at: CGPoint(x: x(item.start), y: chordY), isCurrent: isCurrent)
        }
        if let syllables = text?[line] { drawText(context, syllables, phrase, area: area, x: x, beat: beat, isCurrent: isCurrent) }

        guard isCurrent, beat >= 0 else { return }
        context.stroke(Path { $0.move(to: CGPoint(x: x(beat), y: area.minY)); $0.addLine(to: CGPoint(x: x(beat), y: area.maxY)) }, with: .color(.markHeard), lineWidth: 3)
    }

    /// Gespielte Akkorde tragen ein Zeichen: Haken, früh, spät oder nicht gehört.
    private func drawChord(_ context: GraphicsContext, _ label: String, number: Int, at point: CGPoint, isCurrent: Bool) {
        var mark = "", color = Color.fg
        if number < results.count {
            switch results[number]?.timing {
            case .exact: (mark, color) = (" ✓", .success)
            case .early: (mark, color) = (" ←", .warning)
            case .late: (mark, color) = (" →", .warning)
            case nil: (mark, color) = (" –", .fgMuted)
            }
        }
        context.draw(Text(label + mark).font(isCurrent ? .feedback : .heading).foregroundStyle(color), at: CGPoint(x: point.x + 6, y: point.y), anchor: .leading)
    }

    /// Silben stehen unter ihrem Ton. Ist dort kein Platz, rücken sie nach rechts, zu lange Zeilen werden kleiner.
    private func drawText(_ context: GraphicsContext, _ syllables: [String], _ phrase: SingAlong.Phrase, area: CGRect, x: (Double) -> CGFloat, beat: Double, isCurrent: Bool) {
        var items: [(text: GraphicsContext.ResolvedText, x: CGFloat, width: CGFloat, isSung: Bool)] = []
        var edge = area.minX
        for (number, syllable) in syllables.enumerated() where !syllable.isEmpty {
            let tone = phrase.tones[number]
            // Gehaltene Silben klingen bis zur nächsten.
            let next = phrase.tones.indices.first { $0 > number && !syllables[$0].isEmpty }.map { phrase.tones[$0].start } ?? phrase.end
            let isSung = isCurrent && beat >= tone.start && beat < next
            let resolved = context.resolve(Text(syllable).font(isCurrent ? .next : .bodyText).foregroundStyle(isCurrent ? Color.fg : .fgMuted))
            let width = resolved.measure(in: CGSize(width: 1_000, height: 100)).width
            let left = max(edge, x(tone.start))
            items.append((resolved, left, width, isSung))
            edge = left + width + (syllable.hasSuffix("-") ? 1 : 6)
        }
        let scale = min(1, area.width / max(1, edge - area.minX))
        let y = area.maxY - (isCurrent ? 18 : 12)
        for item in items {
            var layer = context
            layer.translateBy(x: area.minX + (item.x - area.minX) * scale, y: y)
            layer.scaleBy(x: scale, y: scale)
            layer.draw(item.text, at: .zero, anchor: .leading)
            if item.isSung { layer.fill(Path(roundedRect: CGRect(x: 0, y: 14, width: item.width, height: 3), cornerRadius: 1.5), with: .color(.markHeard)) }
        }
    }
}
