import GuitarCore
import SwiftUI

/// Dünner Fortschrittsbalken, `value` von 0 bis 1.
struct ProgressLine: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Double
    var track = Color.surface

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                track
                Color.success.frame(width: proxy.size.width * value)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: value)
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel(tr("Fortschritt", "Progress"))
        .accessibilityValue(tr("\(Int((value * 100).rounded())) Prozent", "\(Int((value * 100).rounded())) percent"))
    }
}
