import GuitarCore
import SwiftUI

/// Erklärseite: links die Zeichnung, rechts zu jeder Ziffer ein Satz.
struct BasicsView: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson
    let basics: Basics

    var body: some View {
        HStack(alignment: .center, spacing: 40) {
            BasicsFigure(figure: basics.figure, leftHanded: model.leftHanded)
                .frame(maxWidth: 620, maxHeight: 560)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 20) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(lesson.title).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                        if !lesson.hasExercise { Text(lesson.text).font(.lead).foregroundStyle(Color.fg) }
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(basics.points.indices, id: \.self) { index in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text("\(index + 1)").font(.label).foregroundStyle(Color.onAccent)
                                        .frame(width: 24, height: 24).background(Color.accent, in: .circle)
                                    Text(basics.points[index]).font(.lead).foregroundStyle(Color.fg)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        Label(lesson.tip, systemImage: "lightbulb").font(.bodyText).foregroundStyle(Color.fgMuted)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                UiButton(title: lesson.hasExercise ? tr("Weiter zur Übung", "Continue to exercise") : tr("Verstanden", "Got it"),
                         icon: lesson.hasExercise ? "arrow.right" : "checkmark", kind: .primary) { model.finishReading() }
                    .keyboardShortcut(.defaultAction)
            }
            .frame(width: 400)
        }
        .padding(EdgeInsets(top: 12, leading: 36, bottom: 32, trailing: 36))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
