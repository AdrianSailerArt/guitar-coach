import GuitarCore
import SwiftUI

/// Verbindet den Hals mit dem, was gerade geübt, gespielt oder gestimmt wird.
struct NeckStage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        FretboardView(marks: marks, mutedStrings: mutedStrings, fretCount: fretCount, leftHanded: model.leftHanded,
                      ringing: ringing, loudness: min(1, model.level * 14), summary: summary)
    }

    /// Nur so viele Bünde wie nötig, damit die Punkte groß bleiben.
    private var fretCount: Int {
        let highest: Int = if case .practice(let steps)? = model.lesson?.exercise {
            steps.flatMap(\.positions).map(\.fret).max() ?? 0
        } else { 0 }
        return highest <= 5 ? 7 : highest <= 10 ? 12 : Guitar.fretCount
    }

    private var ringing: Set<FretPosition> {
        if model.isTuning { return Set([model.tuner.string].compactMap { $0 }.map { FretPosition($0, 0) }) }
        if case .chord(let shape)? = model.currentStep { return Set(shape.positions) }
        guard let heard = model.heard else { return [] }
        if case .note(let note)? = model.currentStep, note.position.midi == heard { return [note.position] }
        // Ohne Ziel die Lage mit dem niedrigsten Bund annehmen.
        return Set([Guitar.positions(of: heard).min { $0.fret < $1.fret }].compactMap { $0 })
    }

    private var heardMarks: [FretboardMark] {
        guard let heard = model.heard else { return [] }
        return Guitar.positions(of: heard).map {
            FretboardMark(id: "gehört-\($0.string)", position: $0, kind: .heard, label: Note.name(heard))
        }
    }

    private var marks: [FretboardMark] {
        if model.isTuning {
            guard let string = model.tuner.string else { return [] }
            let open = FretPosition(string, 0)
            return [FretboardMark(id: "saite", position: open, kind: model.tuner.verdict == .inTune ? .correct : .target, label: Note.name(open.midi))]
        }
        switch model.currentStep {
        case .chord(let shape):
            var used: [Int: Int] = [:]
            return shape.positions.map { position in
                let finger = shape.fingers[position.string]
                used[finger, default: 0] += 1
                let id = finger == 0 ? "leer-\(position.string)" : "finger-\(finger)-\(used[finger] ?? 0)"
                return FretboardMark(id: id, position: position, kind: .target,
                                     label: finger > 0 ? "\(finger)" : Note.name(position.midi), finger: finger)
            }
        case .note(let note):
            let target = note.position
            var upcoming: FretboardMark?
            if case .note(let next)? = model.nextStep, next.position != target {
                upcoming = FretboardMark(id: "danach", position: next.position, kind: .upcoming,
                                         label: Note.name(next.position.midi), finger: next.finger)
            }
            let heardTarget = model.heard == target.midi
            return (heardTarget ? [] : heardMarks) + [upcoming].compactMap { $0 }
                + [FretboardMark(id: "ziel", position: target, kind: heardTarget ? .correct : .target, label: Note.name(target.midi), finger: note.finger)]
        case nil:
            return heardMarks
        }
    }

    private var mutedStrings: Set<Int> {
        guard case .chord(let shape)? = model.currentStep else { return [] }
        return Set(shape.frets.indices.filter { shape.frets[$0] == nil })
    }

    private var summary: String {
        let targets = marks.filter { $0.kind == .target || $0.kind == .correct }.map { mark in
            let string = Guitar.stringNames[mark.position.string]
            return mark.position.fret == 0 ? "Saite \(string) leer" : "Saite \(string), Bund \(mark.position.fret)"
        }
        let muted = mutedStrings.sorted().map { "Saite \(Guitar.stringNames[$0]) nicht anschlagen" }
        return targets.isEmpty && muted.isEmpty ? "Keine Markierung" : (targets + muted).joined(separator: "; ")
    }
}
