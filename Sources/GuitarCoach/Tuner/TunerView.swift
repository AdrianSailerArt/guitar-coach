import GuitarCore
import SwiftUI

struct TunerView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 24) {
                Text(model.tuner.string.map { Note.name(Guitar.openStrings[$0]) } ?? "–")
                    .font(.display)
                    .foregroundStyle(model.tuner.verdict == .inTune ? Color.success : .fg)
                    .frame(width: 80)
                    .accessibilityLabel(model.tuner.string.map { "Saite \(Guitar.stringNames[$0])" } ?? "Keine Saite erkannt")
                TunerGauge(cents: model.tuner.cents, inTune: model.tuner.verdict == .inTune)
                    .frame(maxWidth: 520)
                    .frame(height: 64)
            }
            advice
            Text(model.tuner.frequency.map { String(format: "%.1f Hz", locale: Locale(identifier: "de_DE"), $0) } ?? " ")
                .font(.meta).monospacedDigit().foregroundStyle(Color.fgMuted)
            strings
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var advice: some View {
        switch model.tuner.verdict {
        case .tooLow: Notice(tone: .warning, text: "Zu tief: Saite spannen")
        case .tooHigh: Notice(tone: .warning, text: "Zu hoch: Saite lockern")
        case .inTune: Notice(tone: .success, text: "Stimmt")
        case nil: Notice(tone: .neutral, text: "Schlage eine einzelne Saite an")
        }
    }

    private var strings: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                choice("Automatisch", string: nil)
                ForEach(Guitar.openStrings.indices, id: \.self) { choice(Guitar.stringNames[$0], string: $0) }
            }
            Text("Stark verstimmt? Wähle die Saite fest aus.").font(.meta).foregroundStyle(Color.fgMuted)
        }
    }

    private func choice(_ title: String, string: Int?) -> some View {
        let isSelected = model.tuner.lockedString == string
        let isTuned = string.map(model.tuner.tuned.contains) ?? false
        return Button { model.tuner.lockedString = string } label: {
            HStack(spacing: 4) {
                if isTuned { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success) }
                Text(title).font(.label).foregroundStyle(Color.fg)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 32)
            .background(Color.surface, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isSelected ? Color.accent : .line, lineWidth: isSelected ? 2 : 1) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isTuned ? "\(title), gestimmt" : title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Skala von -50 bis +50 Cent.
private struct TunerGauge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let cents: Double?
    let inTune: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let position = { (value: Double) in width * (max(-50, min(50, value)) + 50) / 100 }
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 4).fill(Color.success.opacity(0.25))
                    .frame(width: width / 10, height: 40).offset(x: position(-5))
                ForEach(Array(stride(from: -50, through: 50, by: 10)), id: \.self) { mark in
                    Rectangle().fill(Color.fgMuted)
                        .frame(width: 1, height: mark == 0 ? 40 : 16)
                        .offset(x: position(Double(mark)), y: mark == 0 ? 0 : 12)
                }
                if let cents {
                    Capsule().fill(inTune ? Color.success : .accent)
                        .frame(width: 6, height: 40)
                        .offset(x: position(cents) - 3)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: cents)
                }
                HStack {
                    Text("tiefer")
                    Spacer()
                    Text("höher")
                }
                .font(.meta).foregroundStyle(Color.fgMuted).offset(y: 46)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Abweichung")
        .accessibilityValue(cents.map { "\(Int($0.rounded())) Cent" } ?? "kein Ton")
    }
}
