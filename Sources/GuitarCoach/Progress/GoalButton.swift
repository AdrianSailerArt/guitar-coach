import GuitarCore
import SwiftUI

/// Kleiner Ring in der Kopfzeile: geübte Minuten von heute, öffnet den Fortschritt.
struct GoalButton: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false

    var body: some View {
        let isReached = model.minutesToday >= model.dailyGoal
        Button { model.openProgress() } label: {
            HStack(spacing: 8) {
                ZStack {
                    Circle().stroke(Color.line, lineWidth: 3)
                    Circle().trim(from: 0, to: model.goalShare).stroke(Color.success, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
                    if isReached { Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundStyle(Color.success) }
                }
                .frame(width: 18, height: 18)
                Text("\(model.minutesToday)/\(model.dailyGoal)").font(.label).monospacedDigit().foregroundStyle(isHovered ? Color.fg : .fgMuted).fixedSize()
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 38)
            .background(isHovered ? Color.surface : .bg, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(tr("Heute \(model.minutesToday) von \(model.dailyGoal) Minuten geübt. Fortschritt öffnen", "\(model.minutesToday) of \(model.dailyGoal) minutes practised today. Open progress"))
        .accessibilityLabel(tr("Fortschritt öffnen", "Open progress"))
        .accessibilityValue(tr("Heute \(model.minutesToday) von \(model.dailyGoal) Minuten geübt", "\(model.minutesToday) of \(model.dailyGoal) minutes practised today"))
    }
}

/// Eine Zeile zum Tagesziel, steht auch am Ende jeder Lektion.
struct GoalNotice: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.minutesToday >= model.dailyGoal {
            Notice(tone: .success, text: tr("Tagesziel geschafft: \(model.minutesToday) Minuten", "Daily goal reached: \(model.minutesToday) minutes"))
        } else {
            Text(tr("Heute \(model.minutesToday) von \(model.dailyGoal) Minuten geübt", "\(model.minutesToday) of \(model.dailyGoal) minutes practised today"))
                .font(.heading).monospacedDigit().foregroundStyle(Color.fgMuted)
        }
    }
}
