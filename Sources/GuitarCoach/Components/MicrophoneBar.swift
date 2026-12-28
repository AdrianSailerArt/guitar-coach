import SwiftUI

/// Pegel im Normalfall, sonst der Fehler mit nächstem Schritt.
struct MicrophoneBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 12) {
            switch model.microphone {
            case .starting:
                ProgressView().controlSize(.small)
                Text("Mikrofon startet. Falls macOS fragt, erlaube den Zugriff.").font(.meta).foregroundStyle(Color.fgMuted)
            case .listening:
                Image(systemName: "mic.fill").foregroundStyle(Color.success)
                Text(model.isPlaying ? "Pausiert beim Vorspielen" : "Mikrofon hört zu").font(.meta).foregroundStyle(Color.fgMuted)
                LevelMeter()
                devicePicker
            case .denied:
                Notice(tone: .danger, text: "Kein Zugriff auf das Mikrofon. Erlaube ihn in den Systemeinstellungen und starte die App neu.")
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                    UiButton(title: "Einstellungen öffnen", icon: "gear") { NSWorkspace.shared.open(url) }
                }
            case .noDevice:
                Notice(tone: .danger, text: "Kein Mikrofon gefunden. Schließe eins an.")
                retry
            case .failed(let message):
                Notice(tone: .danger, text: "Das Mikrofon startet nicht: \(message)")
                retry
            }
        }
    }

    private var retry: some View {
        UiButton(title: "Erneut versuchen", icon: "arrow.clockwise") { model.startListening() }
    }

    private var devicePicker: some View {
        Picker("Mikrofon", selection: Binding(get: { model.inputDevice ?? "" }, set: { model.selectInput($0) })) {
            ForEach(model.inputDevices) { Text($0.name).tag($0.id) }
        }
        .fixedSize()
    }
}

/// Eigene View, damit der schnelle Pegel nicht die Mikrofonauswahl neu zeichnet.
private struct LevelMeter: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        // Logarithmisch: -60 dB bis 0 dB.
        let amount = max(0, min(1, (20 * log10(max(model.level, 0.000_1)) + 60) / 60))
        Capsule().fill(Color.line)
            .frame(width: 120, height: 6)
            .overlay(alignment: .leading) { Capsule().fill(Color.success).frame(width: 120 * amount) }
            .accessibilityHidden(true)
    }
}
