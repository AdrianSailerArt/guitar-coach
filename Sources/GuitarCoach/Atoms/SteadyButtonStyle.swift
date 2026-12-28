import SwiftUI

/// Wie `.plain`, aber gesperrt nicht zusätzlich abgedunkelt: Die Farbe `fgMuted` bleibt so gut lesbar.
struct SteadyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == SteadyButtonStyle {
    static var steady: Self { Self() }
}
