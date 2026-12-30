import GuitarCore
import SwiftUI

/// Der Griff zum aktuellen Schritt, in jeder Ansicht oben rechts direkt über dem Hals.
struct CurrentGrip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let isCorrect = if case .note(let note)? = model.currentStep { model.heard == note.midi } else { model.isTuning && model.tuner.verdict == .inTune }
        GripPreview(grip: grip, isCorrect: isCorrect, leftHanded: model.leftHanded).frame(width: 290).frame(maxHeight: 196)
    }

    private var grip: Grip? {
        if model.isTuning { return model.tuner.string.map { Grip(.note(NoteStep(FretPosition($0, 0), finger: 0))) } }
        return model.currentStep.map(Grip.init)
    }
}

/// Der aktuelle Griff als kleines Diagramm mit Hand: tiefe E-Saite links, Sattel oben.
struct GripPreview: View {
    let grip: Grip?
    var isCorrect = false
    var leftHanded = false
    var showsHand = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(grip?.title ?? tr("Griff", "Chord shape")).font(.heading).foregroundStyle(Color.fg)
                Text(grip?.hint ?? tr("Noch kein Ton", "No note yet")).font(.meta).foregroundStyle(Color.fgMuted)
            }
            .lineLimit(1)
            HStack(spacing: 14) {
                GripDiagram(grip: grip, isCorrect: isCorrect, leftHanded: leftHanded)
                if showsHand { HandView(fingers: grip?.usedFingers ?? [], leftHanded: leftHanded).frame(width: 66, height: 104) }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(tr("Griffvorschau", "Fingering preview"))
        .accessibilityValue(grip?.spoken ?? tr("Kein Griff", "No fingering"))
    }
}

private struct GripDiagram: View {
    let grip: Grip?
    let isCorrect: Bool
    let leftHanded: Bool

    var body: some View {
        Canvas { context, size in
            let base = grip?.baseFret ?? 1
            let top: CGFloat = 20
            let side: CGFloat = 20
            // Platz für die Bundzahl neben dem Diagramm.
            let left: CGFloat = 34
            let stringGap = (size.width - left - side) / 5
            let fretGap = (size.height - top - 4) / CGFloat(Grip.rows)
            let x = { (string: Int) in left + CGFloat(leftHanded ? 5 - string : string) * stringGap }
            let y = { (fret: Int) in top + (CGFloat(fret - base) + 0.5) * fretGap }
            let radius = min(stringGap, fretGap) * 0.46
            let circle = { (center: CGPoint, radius: CGFloat) in
                Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            }

            for row in 0...Grip.rows {
                let lineY = top + CGFloat(row) * fretGap
                let isNut = row == 0 && base == 1
                context.stroke(Path { $0.move(to: CGPoint(x: left, y: lineY)); $0.addLine(to: CGPoint(x: left + 5 * stringGap, y: lineY)) },
                               with: .color(isNut ? .fg : .fgMuted), lineWidth: isNut ? 4 : 1)
                if row < Grip.rows {
                    context.draw(Text("\(base + row)").font(.meta).foregroundStyle(Color.fgMuted), at: CGPoint(x: 6, y: y(base + row)))
                }
            }
            for string in 0..<6 {
                context.stroke(Path { $0.move(to: CGPoint(x: x(string), y: top)); $0.addLine(to: CGPoint(x: x(string), y: top + 4 * fretGap)) },
                               with: .color(.fgMuted), lineWidth: 1 + CGFloat(5 - string) * 0.25)
            }
            guard let grip else { return }

            for string in grip.mutedStrings {
                context.draw(Text("×").font(.heading).foregroundStyle(Color.danger), at: CGPoint(x: x(string), y: 8))
            }
            for open in grip.openStrings {
                let ring = circle(CGPoint(x: x(open.position.string), y: 8), 5)
                if open.isActive, grip.openStrings.count + grip.dots.count == 1 || !grip.dots.allSatisfy(\.isActive) {
                    context.fill(ring, with: .color(isCorrect ? .success : .accent))
                }
                context.stroke(ring, with: .color(.fg), lineWidth: 1.5)
            }
            if let barre = grip.barre {
                let ends = [x(barre.strings.lowerBound), x(barre.strings.upperBound)].sorted()
                context.fill(Path(roundedRect: CGRect(x: ends[0] - radius, y: y(barre.fret) - radius,
                                                      width: ends[1] - ends[0] + radius * 2, height: radius * 2), cornerRadius: radius),
                             with: .color(.finger(1)))
            }
            for dot in grip.dots {
                let center = CGPoint(x: x(dot.position.string), y: y(dot.position.fret))
                context.fill(circle(center, radius), with: .color(dot.isActive && isCorrect ? .markCorrect : .finger(dot.finger)))
                // Beim Zupfen umrandet der Ring die Saite, die jetzt dran ist.
                if dot.isActive, !grip.dots.allSatisfy(\.isActive) {
                    context.stroke(circle(center, radius + 2), with: .color(.fg), lineWidth: 2)
                }
                context.draw(Text("\(dot.finger)").font(.label).foregroundStyle(Color.onMark), at: center)
            }
        }
    }
}

/// Greifhand mit Blick auf die Handfläche. Benutzte Finger sind farbig.
private struct HandView: View {
    let fingers: Set<Int>
    let leftHanded: Bool

    var body: some View {
        Canvas { context, size in
            let unit = size.width / 5
            let mirror = { (rect: CGRect) in
                leftHanded ? CGRect(x: size.width - rect.maxX, y: rect.minY, width: rect.width, height: rect.height) : rect
            }
            let palmTop = size.height * 0.56
            let palm = mirror(CGRect(x: unit, y: palmTop, width: unit * 4, height: size.height - palmTop))
            context.fill(Path(roundedRect: palm, cornerRadius: unit * 0.9), with: .color(.line))

            // Daumen schräg am Handballen.
            var thumb = context
            let pivot = CGPoint(x: leftHanded ? size.width - unit * 1.5 : unit * 1.5, y: size.height * 0.86)
            thumb.translateBy(x: pivot.x, y: pivot.y)
            thumb.rotate(by: .degrees(leftHanded ? 38 : -38))
            thumb.fill(Path(roundedRect: CGRect(x: -unit * 0.45, y: -unit * 2.2, width: unit * 0.9, height: unit * 2.5), cornerRadius: unit * 0.45),
                       with: .color(.line))

            for (finger, top) in [(1, 0.12), (2, 0.0), (3, 0.07), (4, 0.22)] {
                let rect = mirror(CGRect(x: unit * CGFloat(finger) + 1, y: size.height * top, width: unit - 2, height: palmTop - size.height * top + unit))
                context.fill(Path(roundedRect: rect, cornerRadius: unit * 0.45), with: .color(.line))
                let tip = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.width + 4)
                let isUsed = fingers.contains(finger)
                if isUsed { context.fill(Path(roundedRect: tip, cornerRadius: unit * 0.45), with: .color(.finger(finger))) }
                context.draw(Text("\(finger)").font(.meta).foregroundStyle(isUsed ? Color.onMark : .fg), at: CGPoint(x: tip.midX, y: tip.midY))
            }
        }
    }
}
