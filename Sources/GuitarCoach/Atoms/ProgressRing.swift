import SwiftUI

struct ProgressRing: View {
    let value: Int
    let total: Int
    let label: String

    var body: some View {
        ZStack {
            Circle().stroke(Color.line, lineWidth: 5)
            Circle().trim(from: 0, to: CGFloat(value) / CGFloat(max(total, 1)))
                .stroke(Color.success, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(label).font(.heading).foregroundStyle(Color.fg)
        }
        .frame(width: 46, height: 46)
        .accessibilityElement()
        .accessibilityLabel("\(value) von \(total) Lektionen erledigt")
    }
}
