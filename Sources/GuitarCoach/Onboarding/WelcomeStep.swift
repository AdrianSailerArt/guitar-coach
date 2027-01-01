import GuitarCore
import SwiftUI

/// Begrüßung mit den Angaben, die den Einstieg bestimmen.
struct WelcomeStep: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 30) {
            OnboardingIntro(title: tr("Willkommen bei Guitar Coach", "Welcome to Guitar Coach"),
                            text: tr("Du spielst auf deiner Gitarre, die App hört zu und sagt dir, ob der Ton stimmt.",
                                     "You play your guitar, the app listens and tells you whether the note is right."))
            // Jede Sprache steht in sich selbst da, damit man sie auch in der falschen findet.
            choice("Sprache / Language") {
                UiSegment(label: "Sprache / Language", options: [(Language.de, "Deutsch"), (.en, "English")], selection: $model.language)
            }
            choice(tr("Wie hältst du die Gitarre?", "How do you hold the guitar?")) {
                UiSegment(label: tr("Spielhand", "Playing hand"), options: [(false, tr("Rechtshänder", "Right-handed")), (true, tr("Linkshänder", "Left-handed"))],
                          selection: $model.leftHanded)
            }
            choice(tr("Wie gut spielst du schon?", "How well do you play?")) {
                UiSegment(label: tr("Erfahrung", "Experience"),
                          options: [(Experience.new, tr("Ich fange neu an", "I’m new")), (.chords, tr("Ich kann einfache Akkorde", "I know basic chords")),
                                    (.advanced, tr("Ich spiele schon länger", "I’ve played for a while"))],
                          selection: $model.experience)
                if let level = model.plannedLevel {
                    Text(tr("Du beginnst mit Stufe \(level.id): \(level.title). Das kannst du später ändern.",
                            "You’ll start at level \(level.id): \(level.title). You can change this later."))
                        .font(.bodyText).foregroundStyle(Color.fgMuted)
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                Label(tr("Als Nächstes braucht die App dein Mikrofon. Falls macOS fragt, erlaube den Zugriff. Es wird nichts aufgenommen.",
                         "Next, the app needs your microphone. If macOS asks, allow access. Nothing is recorded."), systemImage: "mic")
                    .font(.bodyText).foregroundStyle(Color.fg).fixedSize(horizontal: false, vertical: true)
                UiButton(title: tr("Los geht’s", "Let’s go"), icon: "arrow.right", kind: .primary) { model.advanceOnboarding() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .frame(maxWidth: 720, maxHeight: .infinity, alignment: .leading)
        .padding(36)
    }

    private func choice<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.heading).foregroundStyle(Color.fg)
            content()
        }
    }
}
