import GuitarCore
import SwiftUI

struct TopBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ZStack {
            HStack(spacing: 14) {
                UiButton(title: "Lektionen", icon: "square.grid.2x2", kind: .quiet) { model.isMenuOpen = true }
                    .keyboardShortcut("l")
                    .help("Lektionen öffnen (⌘L)")
                Text(model.lesson?.title ?? "Stimmgerät").font(.heading).foregroundStyle(Color.fg)
                    .lineLimit(1).truncationMode(.tail).frame(maxWidth: 240, alignment: .leading).accessibilityAddTraits(.isHeader)
                Spacer()
                MicrophoneMenu()
                if model.page != .tuner {
                    UiButton(title: "Stimmen", icon: "tuningfork", kind: .quiet) { model.open(.tuner) }
                }
            }
            if !model.isTuning {
                UiSegment(label: "Modus", options: [(LessonMode.practice, "Üben"), (.play, "Spielen")], selection: $model.mode)
            }
        }
        // Links sitzen die Fensterknöpfe.
        .padding(.leading, 84)
        .padding(.trailing, 20)
        .frame(height: 56)
    }
}

/// Dünne Linie am oberen Rand.
struct ProgressLine: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color.surface
                Color.success.frame(width: proxy.size.width * value)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: value)
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel("Fortschritt")
        .accessibilityValue("\(Int((value * 100).rounded())) Prozent")
    }
}
