import GuitarCore
import SwiftUI

/// Was nicht gestimmt hat und darunter, was hilft.
struct TipNotice: View {
    let tip: Tip

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Notice(tone: .warning, text: tip.headline, font: .feedback)
            Text(tip.detail).font(.lead).foregroundStyle(Color.fg).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
