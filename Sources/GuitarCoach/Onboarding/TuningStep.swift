import GuitarCore
import SwiftUI

/// Stimmen von der tiefen zur hohen Saite, mit dem vorhandenen Stimmgerät.
struct TuningStep: View {
    @Environment(AppModel.self) private var model

    let isFirstRun: Bool

    private var isComplete: Bool { TuningGuide.isComplete(model.tuner) }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 32) {
                    instructions.frame(width: 400, alignment: .leading)
                    // Fertig heißt fertig: Danach hört die Einführung nicht mehr zu.
                    TunerView(noticesOtherStrings: true).disabled(isComplete)
                }
                .padding(EdgeInsets(top: 12, leading: 36, bottom: 20, trailing: 28))
                .frame(maxHeight: .infinity)
                NeckStage().frame(height: max(220, proxy.size.height * 0.36))
            }
        }
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 18) {
            if isComplete {
                OnboardingIntro(title: tr("Deine Gitarre ist gestimmt", "Your guitar is in tune"),
                                text: tr("Alles bereit für deine Lektion.", "You’re ready for your lesson."))
            } else {
                OnboardingIntro(title: title, text: tr("Schlage sie einzeln an und drehe langsam am Wirbel, bis der Punkt in der Mitte steht.",
                                                       "Pluck it on its own and slowly turn its tuning peg until the dot sits in the middle."))
                if let string = model.tuner.lockedString {
                    Label(Self.place(string), systemImage: "hand.point.right").font(.bodyText).foregroundStyle(Color.fg)
                }
            }
            Text(tr("\(model.tuner.tuned.count) von \(Guitar.openStrings.count) Saiten gestimmt", "\(model.tuner.tuned.count) of \(Guitar.openStrings.count) strings in tune"))
                .font(.heading).monospacedDigit().foregroundStyle(isComplete ? Color.success : .fgMuted)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                UiButton(title: tr("Zurück", "Back"), icon: "arrow.left") { model.goBackInOnboarding() }
                if isComplete {
                    UiButton(title: isFirstRun ? tr("Erste Lektion starten", "Start first lesson") : tr("Weiter zur Lektion", "Continue to lesson"), icon: "arrow.right", kind: .primary) { model.closeOnboarding() }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
    }

    private var title: String {
        guard let string = model.tuner.lockedString else { return tr("Stimme deine Gitarre", "Tune your guitar") }
        return tr("Jetzt: Saite „\(Guitar.stringNames[string])“", "Now: \(Guitar.stringNames[string]) string")
    }

    /// Wo die Saite liegt, wenn man die Gitarre in der Hand hält.
    private static func place(_ string: Int) -> String {
        switch string {
        case 0: tr("Die dickste Saite, ganz oben beim Spielen", "The thickest string, at the top as you play")
        case 5: tr("Die dünnste Saite, ganz unten beim Spielen", "The thinnest string, at the bottom as you play")
        default: tr("Die \(string + 1). Saite von oben beim Spielen", "String \(string + 1) from the top as you play")
        }
    }
}
