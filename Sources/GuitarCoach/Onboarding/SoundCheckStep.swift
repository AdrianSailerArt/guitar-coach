import GuitarCore
import SwiftUI

/// Mikrofontest: drei Anschläge, damit klar ist, dass die App die Gitarre hört.
struct SoundCheckStep: View {
    @Environment(AppModel.self) private var model
    let check: SoundCheck

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            OnboardingIntro(title: tr("Hört dich die App?", "Can the app hear you?"),
                            text: tr("Schlage dreimal eine beliebige Saite an. Der Balken zeigt, wie laut du ankommst.",
                                     "Pluck any string three times. The bar shows how loud you sound."))
            if model.microphone == .listening {
                LevelMeter(size: CGSize(width: 520, height: 18))
                if check.isPassed {
                    Notice(tone: .success, text: tr("Ich höre dich", "I can hear you"), font: .feedback)
                } else {
                    Notice(tone: .neutral, text: tr("\(check.plucks) von \(SoundCheck.goal) Anschlägen gehört", "Heard \(check.plucks) of \(SoundCheck.goal) plucks"), font: .feedback)
                }
                if check.needsHelp, !check.isPassed { help }
            }
            HStack(spacing: 10) {
                UiButton(title: tr("Zurück", "Back"), icon: "arrow.left") { model.goBackInOnboarding() }
                UiButton(title: tr("Weiter", "Continue"), icon: "arrow.right", kind: .primary) { model.advanceOnboarding() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!check.isPassed || model.microphone != .listening)
            }
        }
        .frame(maxWidth: 720, maxHeight: .infinity, alignment: .leading)
        .padding(36)
        .onChange(of: check.plucks) {
            AccessibilityNotification.Announcement(check.isPassed ? tr("Ich höre dich", "I can hear you") : "\(check.plucks)").post()
        }
    }

    private var help: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("Kommt nichts an?", "Nothing coming through?")).font(.heading).foregroundStyle(Color.fg)
            Text(tr("Setz dich näher an den Mac und schlage kräftiger an. Bewegt sich der Balken nicht, wähle ein anderes Mikrofon.",
                    "Sit closer to your Mac and pluck harder. If the bar doesn’t move, choose a different microphone."))
                .font(.bodyText).foregroundStyle(Color.fg).fixedSize(horizontal: false, vertical: true)
            MicrophonePicker()
        }
    }
}
