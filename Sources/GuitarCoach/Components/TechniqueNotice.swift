import GuitarCore
import SwiftUI

/// Hinweis zur Technik unter der eigentlichen Rückmeldung. Er hält das Spiel nicht an.
struct TechniqueNotice: View {
    let hint: TechniqueHint?

    var body: some View {
        if let hint { Notice(tone: .warning, text: text(hint), font: .bodyText) }
    }

    private func text(_ hint: TechniqueHint) -> String {
        switch hint {
        case .struck: tr("Klang neu angeschlagen. Zupfe nur den ersten Ton.", "Sounded plucked again. Pluck only the first note.")
        case .ringing: tr("Klang lange nach. Leg den Handballen etwas fester an den Steg.", "Rang for too long. Press the heel of your hand a little more firmly at the bridge.")
        case .weakChord(let missing):
            missing.isEmpty ? tr("Der Akkord klang nicht sauber.", "The chord didn’t sound clean.") : tr("Im Akkord kaum zu hören", "Barely audible in the chord") + ": \(missing.map(Note.name).joined(separator: ", "))"
        }
    }
}
