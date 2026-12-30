import GuitarCore
import SwiftUI

/// Der aktuelle Ton oder Akkord, riesig, daneben was danach kommt und die Rückmeldung.
struct StepHero<Feedback: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let label: String
    let upcoming: [String]
    /// Was die Hände tun, bei Techniken.
    var instruction: String?
    @ViewBuilder let feedback: Feedback

    var body: some View {
        HStack(alignment: .center, spacing: 32) {
            Text(label)
                .font(.hero).foregroundStyle(Color.fg)
                .lineLimit(1).minimumScaleFactor(0.35)
                .frame(minWidth: 110, maxWidth: 420, alignment: .leading)
                .fixedSize(horizontal: label.count <= 4, vertical: false)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: label)
                .accessibilityLabel(tr("Spiele jetzt \(label)", "Now play \(label)"))
            VStack(alignment: .leading, spacing: 12) {
                if let next = upcoming.first {
                    HStack(spacing: 14) {
                        Text(tr("dann \(next)", "then \(next)")).foregroundStyle(Color.fg)
                        Text(upcoming.dropFirst().joined(separator: "  ")).foregroundStyle(Color.fgMuted)
                    }
                    .font(.next).lineLimit(1)
                } else {
                    Text(tr("Letzter Schritt", "Last step")).font(.next).foregroundStyle(Color.fgMuted)
                }
                if let instruction { Text(instruction).font(.lead).foregroundStyle(Color.fg) }
                feedback
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
