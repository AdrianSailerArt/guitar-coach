import SwiftUI

/// Kleine Anzeige mit Pegel, im Menü lässt sich das Mikrofon wechseln.
struct MicrophoneMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.microphone == .listening {
            Menu {
                Picker("Mikrofon", selection: Binding(get: { model.inputDevice ?? "" }, set: { model.selectInput($0) })) {
                    ForEach(model.inputDevices) { Text($0.name).tag($0.id) }
                }
                .pickerStyle(.inline)
            } label: {
                Label(model.isPlaying ? "Mikrofon pausiert" : "Mikrofon", systemImage: model.isPlaying ? "mic.slash" : "mic")
                    .font(.label).foregroundStyle(Color.fgMuted)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            LevelMeter()
        }
    }
}

/// Nur sichtbar, solange das Mikrofon nicht läuft: Problem mit nächstem Schritt.
struct MicrophoneProblem: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 14) {
            switch model.microphone {
            case .listening:
                EmptyView()
            case .starting:
                ProgressView().controlSize(.small)
                Text("Mikrofon startet. Falls macOS fragt, erlaube den Zugriff.").font(.bodyText).foregroundStyle(Color.fg)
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
        .padding(.horizontal, 24)
        .padding(.vertical, model.microphone == .listening ? 0 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface)
    }

    private var retry: some View {
        UiButton(title: "Erneut versuchen", icon: "arrow.clockwise") { model.startListening() }
    }
}

/// Eigene View, damit der schnelle Pegel nicht das Mikrofonmenü neu zeichnet.
private struct LevelMeter: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        // Logarithmisch: -60 dB bis 0 dB.
        let amount = max(0, min(1, (20 * log10(max(model.level, 0.000_1)) + 60) / 60))
        Capsule().fill(Color.line)
            .frame(width: 70, height: 5)
            .overlay(alignment: .leading) { Capsule().fill(Color.success).frame(width: 70 * amount) }
            .accessibilityHidden(true)
    }
}
