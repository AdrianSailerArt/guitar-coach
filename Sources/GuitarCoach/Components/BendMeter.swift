import GuitarCore
import SwiftUI

/// Zeigt beim Ziehen, wie weit der Ton noch vom Ziel entfernt ist.
struct BendMeter: View {
    /// Abstand zum Ziel in Cent, negativ = zu tief, nil = kein passender Ton zu hören.
    let cents: Double?
    private static let range = -200.0...100.0
    private static let tolerance = 25.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Notice(tone: tone, text: text, font: .feedback)
            Canvas { context, size in
                let x = { (value: Double) in
                    let clamped = min(max(value, Self.range.lowerBound), Self.range.upperBound)
                    return 8 + (size.width - 16) * (clamped - Self.range.lowerBound) / (Self.range.upperBound - Self.range.lowerBound)
                }
                context.fill(Path(roundedRect: CGRect(x: 0, y: 8, width: size.width, height: 8), cornerRadius: 4), with: .color(.line))
                context.fill(Path(roundedRect: CGRect(x: x(-Self.tolerance), y: 2, width: x(Self.tolerance) - x(-Self.tolerance), height: 20), cornerRadius: 6),
                             with: .color(.success.opacity(0.45)))
                if let cents {
                    context.fill(Path(ellipseIn: CGRect(x: x(cents) - 8, y: 4, width: 16, height: 16)), with: .color(.fg))
                }
            }
            .frame(width: 320, height: 24)
            .accessibilityHidden(true)
        }
    }

    private var tone: Notice.Tone {
        guard let cents else { return .neutral }
        return abs(cents) <= Self.tolerance ? .success : .warning
    }

    private var text: String {
        guard let cents else { return tr("Zupfe und zieh die Saite hoch", "Pluck and bend the string up") }
        if abs(cents) <= Self.tolerance { return tr("Stimmt, halten", "That’s it, hold") }
        return cents < 0 ? tr("Weiter ziehen, noch \(Int(-cents)) Cent", "Keep bending, \(Int(-cents)) cents to go") : tr("Zu hoch, \(Int(cents)) Cent zurück", "Too high, back \(Int(cents)) cents")
    }
}
