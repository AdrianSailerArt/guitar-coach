import SwiftUI

/// Zeichenfläche mit festen Koordinaten für die Grundlagen-Zeichnungen. Für Linkshänder gespiegelt, Ziffern bleiben lesbar.
struct Sketch {
    let context: GraphicsContext
    let bounds: CGSize
    let size: CGSize
    let mirrored: Bool

    private var scale: CGFloat { min(bounds.width / size.width, bounds.height / size.height) }

    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: (bounds.width - size.width * scale) / 2 + (mirrored ? size.width - x : x) * scale,
                y: (bounds.height - size.height * scale) / 2 + y * scale)
    }

    /// Dicke runde Linie durch alle Punkte, für Arme, Beine und Finger.
    func limb(_ points: [(CGFloat, CGFloat)], width: CGFloat, color: Color, smooth: Bool = false) {
        let corners = points.map { point($0.0, $0.1) }
        let path = Path { path in
            guard smooth else { return path.addLines(corners) }
            path.move(to: corners[0])
            for index in 0..<corners.count - 1 {
                let (from, to) = (corners[index], corners[index + 1])
                let (before, after) = (corners[max(0, index - 1)], corners[min(corners.count - 1, index + 2)])
                path.addCurve(to: to, control1: CGPoint(x: from.x + (to.x - before.x) / 6, y: from.y + (to.y - before.y) / 6),
                              control2: CGPoint(x: to.x - (after.x - from.x) / 6, y: to.y - (after.y - from.y) / 6))
            }
        }
        // Der dunkle Rand trennt übereinanderliegende Teile.
        context.stroke(path, with: .color(.bg), style: StrokeStyle(lineWidth: (width + 6) * scale, lineCap: .round, lineJoin: .round))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
    }

    func line(_ from: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat), width: CGFloat, color: Color, dash: [CGFloat] = []) {
        context.stroke(Path { $0.move(to: point(from.0, from.1)); $0.addLine(to: point(to.0, to.1)) }, with: .color(color),
                       style: StrokeStyle(lineWidth: width * scale, lineCap: dash.isEmpty ? .butt : .round, dash: dash.map { $0 * scale }))
    }

    func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, color: Color, outline: Bool = false) {
        let center = point(x, y)
        let path = Path(ellipseIn: CGRect(x: center.x - radius * scale, y: center.y - radius * scale, width: radius * 2 * scale, height: radius * 2 * scale))
        if outline { context.stroke(path, with: .color(.bg), lineWidth: 6 * scale) }
        context.fill(path, with: .color(color))
    }

    /// Geschlossene Form aus Kurven durch die Punkte.
    func blob(_ points: [(CGFloat, CGFloat)], color: Color, outline: Color? = nil) {
        let corners = points.map { point($0.0, $0.1) }
        let path = Path { path in
            for index in corners.indices {
                let (before, from) = (corners[(index + corners.count - 1) % corners.count], corners[index])
                let (to, after) = (corners[(index + 1) % corners.count], corners[(index + 2) % corners.count])
                if index == 0 { path.move(to: from) }
                path.addCurve(to: to, control1: CGPoint(x: from.x + (to.x - before.x) / 6, y: from.y + (to.y - before.y) / 6),
                              control2: CGPoint(x: to.x - (after.x - from.x) / 6, y: to.y - (after.y - from.y) / 6))
            }
            path.closeSubpath()
        }
        if let outline { context.stroke(path, with: .color(outline), lineWidth: 6 * scale) }
        context.fill(path, with: .color(color))
    }

    /// Greifpunkt in der Farbe des Fingers, wie im Griffbild.
    func dot(_ finger: Int, at place: (CGFloat, CGFloat)) {
        circle(place.0, place.1, 16, color: .finger(finger))
        context.draw(Text("\(finger)").font(.system(size: 18 * scale, weight: .bold, design: .rounded)).foregroundStyle(Color.onMark), at: point(place.0, place.1))
    }

    /// Ziffer, die zur Erklärung daneben gehört. Die Linie zeigt auf die gemeinte Stelle.
    func marker(_ number: Int, at place: (CGFloat, CGFloat), pointingTo target: (CGFloat, CGFloat)? = nil) {
        if let target {
            line(place, target, width: 1.5, color: .fg)
            circle(target.0, target.1, 3.5, color: .fg)
        }
        circle(place.0, place.1, 13, color: .accent, outline: true)
        context.draw(Text("\(number)").font(.system(size: 15 * scale, weight: .bold, design: .rounded)).foregroundStyle(Color.onAccent), at: point(place.0, place.1))
    }
}
