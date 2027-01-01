import GuitarCore
import SwiftUI

struct TunerView: View {
    @Environment(AppModel.self) private var model
    /// In der Einführung warnt das Stimmgerät, wenn eine andere Saite klingt als die gesuchte.
    var noticesOtherStrings = false

    var body: some View {
        VStack(spacing: 14) {
            TunerDial(note: model.tuner.string.map { Note.name(Guitar.openStrings[$0]) }, cents: model.tuner.cents,
                      inTune: model.tuner.verdict == .inTune)
                .frame(minHeight: 170, maxHeight: 290)
            advice
            strings
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private var advice: some View {
        if noticesOtherStrings, let other = model.tuner.soundsLike, let wanted = model.tuner.lockedString {
            Notice(tone: .warning, text: tr("Klingt nach Saite „\(Guitar.stringNames[other])“, gesucht ist „\(Guitar.stringNames[wanted])“", "Sounds like the \(Guitar.stringNames[other]) string, looking for \(Guitar.stringNames[wanted])"), font: .feedback)
        } else {
            verdict
        }
    }

    @ViewBuilder private var verdict: some View {
        switch model.tuner.verdict {
        case .tooLow: Notice(tone: .warning, text: tr("Zu tief, Saite spannen", "Too low, tighten the string"), font: .feedback)
        case .tooHigh: Notice(tone: .warning, text: tr("Zu hoch, Saite lockern", "Too high, loosen the string"), font: .feedback)
        case .inTune: Notice(tone: .success, text: tr("Stimmt", "In tune"), font: .feedback)
        case nil: Notice(tone: .neutral, text: tr("Schlage eine einzelne Saite an", "Pluck a single string"), font: .feedback)
        }
    }

    private var strings: some View {
        HStack(spacing: 8) {
            choice(tr("Automatisch", "Automatic"), string: nil)
            ForEach(Guitar.openStrings.indices, id: \.self) { choice(Guitar.stringNames[$0], string: $0) }
        }
        .help(tr("Stark verstimmt? Wähle die Saite fest aus.", "Far out of tune? Pick the string yourself."))
    }

    private func choice(_ title: String, string: Int?) -> some View {
        let isSelected = model.tuner.lockedString == string
        let isTuned = string.map(model.tuner.tuned.contains) ?? false
        return Button { model.tuner.lockedString = string } label: {
            HStack(spacing: 6) {
                if isTuned { Image(systemName: "checkmark").foregroundStyle(isSelected ? Color.onAccent : .success) }
                Text(title).foregroundStyle(isSelected ? Color.onAccent : .fg)
            }
            .font(.label)
            .padding(.horizontal, 14)
            .frame(minWidth: 44, minHeight: 36)
            .background(isSelected ? Color.accent : .surface, in: .capsule)
            .overlay { if isTuned { Capsule().strokeBorder(Color.success, lineWidth: 2) } }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isTuned ? tr("\(title), gestimmt", "\(title), tuned") : title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Bogen von -50 bis +50 Cent, der Ton steht groß in der Mitte.
private struct TunerDial: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let note: String?
    let cents: Double?
    let inTune: Bool

    private static let sweep = 75.0

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.height * 0.9, proxy.size.width / 2.2)
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height * 0.98)
            ZStack {
                Canvas { context, _ in
                    let arc = { (from: Double, to: Double, inset: CGFloat) in
                        Path { $0.addArc(center: center, radius: radius - inset, startAngle: .degrees(from * Self.sweep / 50 - 90),
                                         endAngle: .degrees(to * Self.sweep / 50 - 90), clockwise: false) }
                    }
                    if inTune { context.stroke(arc(-50, 50, 9), with: .color(.success.opacity(0.22)), lineWidth: 34) }
                    context.stroke(arc(-50, 50, 9), with: .color(inTune ? .success : .line), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    context.stroke(arc(-5, 5, 9), with: .color(.success), lineWidth: 16)
                    for mark in stride(from: -50.0, through: 50, by: 10) {
                        let angle = (mark * Self.sweep / 50 - 90) * .pi / 180
                        let point = { (distance: CGFloat) in CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance) }
                        context.stroke(Path { $0.move(to: point(radius - 28)); $0.addLine(to: point(radius - (mark == 0 ? 46 : 38))) },
                                       with: .color(.fgMuted), lineWidth: 2)
                    }
                }
                if let cents {
                    Circle().fill(inTune ? Color.success : .fg)
                        .overlay { Circle().strokeBorder(Color.bg, lineWidth: 4) }
                        .frame(width: 34, height: 34)
                        .offset(y: -(radius - 9))
                        .rotationEffect(.degrees(max(-50, min(50, cents)) * Self.sweep / 50))
                        .position(center)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: cents)
                }
                VStack(spacing: 0) {
                    Text(note ?? "–").font(.hero).minimumScaleFactor(0.4).foregroundStyle(inTune ? Color.success : .fg)
                    Text(cents.map { "\($0 > 0 ? "+" : "")\(Int($0.rounded())) \(tr("Cent", "cents"))" } ?? " ").font(.next).monospacedDigit().foregroundStyle(Color.fgMuted)
                }
                .frame(height: radius * 0.72)
                .position(x: center.x, y: center.y - radius * 0.36)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(note.map { tr("Saite \($0)", "String \($0)") } ?? tr("Keine Saite erkannt", "No string detected"))
        .accessibilityValue(cents.map { tr("\(Int($0.rounded())) Cent", "\(Int($0.rounded())) cents") } ?? tr("kein Ton", "no note"))
    }
}
