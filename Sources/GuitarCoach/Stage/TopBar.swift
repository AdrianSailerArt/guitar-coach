import GuitarCore
import SwiftUI

struct TopBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ZStack {
            HStack(spacing: 14) {
                UiButton(title: tr("Lektionen", "Lessons"), icon: "square.grid.2x2", kind: .quiet) { model.isMenuOpen = true }
                    .keyboardShortcut("l")
                    .help(tr("Lektionen öffnen (⌘L)", "Open lessons (⌘L)"))
                Text(model.lesson?.title ?? tr("Stimmgerät", "Tuner")).font(.heading).foregroundStyle(Color.fg)
                    .lineLimit(1).truncationMode(.tail).frame(maxWidth: 240, alignment: .leading).accessibilityAddTraits(.isHeader)
                Spacer()
                GoalButton()
                MicrophoneMenu()
                if model.page != .tuner {
                    UiButton(title: tr("Stimmen", "Tune"), icon: "tuningfork", kind: .quiet) { model.open(.tuner) }
                }
            }
            if !model.isTuning, !model.isReading, model.lesson?.hasExercise == true {
                UiSegment(label: tr("Modus", "Mode"), options: [(LessonMode.practice, tr("Üben", "Practice")), (.play, tr("Spielen", "Play"))], selection: $model.mode)
            }
        }
        // Links sitzen die Fensterknöpfe.
        .padding(.leading, 84)
        .padding(.trailing, 20)
        .frame(height: 56)
    }
}
