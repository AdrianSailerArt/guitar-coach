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
        case .struck: "Klang neu angeschlagen. Zupfe nur den ersten Ton."
        case .ringing: "Klang lange nach. Leg den Handballen etwas fester an den Steg."
        case .weakChord(let missing):
            missing.isEmpty ? "Der Akkord klang nicht sauber." : "Im Akkord kaum zu hören: \(missing.map(Note.name).joined(separator: ", "))"
        }
    }
}
