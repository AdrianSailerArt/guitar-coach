import SwiftUI

/// Rückmeldung mit Symbol und Text, nie nur über Farbe.
struct Notice: View {
    enum Tone { case neutral, success, warning, danger }

    let tone: Tone
    let text: String
    var font = Font.heading

    private var color: Color {
        switch tone {
        case .neutral: .fgMuted
        case .success: .success
        case .warning: .warning
        case .danger: .danger
        }
    }

    private var icon: String {
        switch tone {
        case .neutral: "ear"
        case .success: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .danger: "xmark.octagon.fill"
        }
    }

    var body: some View {
        Label(text, systemImage: icon)
            .font(font)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}
