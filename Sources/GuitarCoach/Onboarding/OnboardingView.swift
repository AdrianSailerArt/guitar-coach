import GuitarCore
import SwiftUI

/// Rahmen der Einführung: Fortschritt, Abbrechen und der aktuelle Schritt.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @AccessibilityFocusState private var isHeaderFocused: Bool
    let onboarding: Onboarding

    private var number: Int { onboarding.step.rawValue + 1 }
    private var count: Int { Onboarding.Step.allCases.count }

    var body: some View {
        VStack(spacing: 0) {
            ProgressLine(value: Double(number) / Double(count))
            HStack {
                Text(tr("Schritt \(number) von \(count)", "Step \(number) of \(count)")).font(.heading).foregroundStyle(Color.fgMuted)
                    .accessibilityFocused($isHeaderFocused)
                Spacer()
                UiButton(title: onboarding.isFirstRun ? tr("Einführung überspringen", "Skip introduction") : tr("Einführung schließen", "Close introduction"),
                         icon: onboarding.isFirstRun ? "forward.fill" : "xmark", kind: .quiet) { model.closeOnboarding() }
            }
            // Links sitzen die Fensterknöpfe.
            .padding(.leading, 84)
            .padding(.trailing, 20)
            .frame(height: 56)
            if onboarding.step != .welcome, model.microphone != .listening { MicrophoneProblem() }
            switch onboarding.step {
            case .welcome: WelcomeStep()
            case .microphone: SoundCheckStep(check: onboarding.soundCheck)
            case .tuning: TuningStep(isFirstRun: onboarding.isFirstRun)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
        .accessibilityAddTraits(.isModal)
        .onChange(of: onboarding.step) { isHeaderFocused = true }
    }
}

/// Überschrift und Erklärung eines Schritts.
struct OnboardingIntro: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            Text(text).font(.lead).foregroundStyle(Color.fg)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
