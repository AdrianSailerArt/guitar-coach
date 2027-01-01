import GuitarCore
import SwiftUI

/// Kleine Anzeige mit Pegel, im Menü lässt sich das Mikrofon wechseln.
struct MicrophoneMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.microphone == .listening {
            MicrophonePicker()
            LevelMeter()
        }
    }
}

struct MicrophonePicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Menu {
            Picker(tr("Mikrofon", "Microphone"), selection: Binding(get: { model.inputDevice ?? "" }, set: { model.selectInput($0) })) {
                ForEach(model.inputDevices) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.inline)
        } label: {
            Label(model.isPlaying ? tr("Mikrofon pausiert", "Microphone paused") : tr("Mikrofon", "Microphone"), systemImage: model.isPlaying ? "mic.slash" : "mic")
                .font(.label).foregroundStyle(Color.fgMuted)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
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
                Text(tr("Mikrofon startet. Falls macOS fragt, erlaube den Zugriff.", "Starting the microphone. If macOS asks, allow access.")).font(.bodyText).foregroundStyle(Color.fg)
            case .denied:
                Notice(tone: .danger, text: tr("Kein Zugriff auf das Mikrofon. Erlaube ihn in den Systemeinstellungen und starte die App neu.", "No access to the microphone. Allow it in System Settings and restart the app."))
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                    UiButton(title: tr("Einstellungen öffnen", "Open settings"), icon: "gear") { NSWorkspace.shared.open(url) }
                }
            case .noDevice:
                Notice(tone: .danger, text: tr("Kein Mikrofon gefunden. Schließe eins an.", "No microphone found. Connect one."))
                retry
            case .failed(let message):
                Notice(tone: .danger, text: tr("Das Mikrofon startet nicht: \(message)", "The microphone won’t start: \(message)"))
                retry
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, model.microphone == .listening ? 0 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface)
    }

    private var retry: some View {
        UiButton(title: tr("Erneut versuchen", "Try again"), icon: "arrow.clockwise") { model.startListening() }
    }
}

/// Eigene View, damit der schnelle Pegel nicht das Mikrofonmenü neu zeichnet.
struct LevelMeter: View {
    @Environment(AppModel.self) private var model
    var size = CGSize(width: 70, height: 5)

    var body: some View {
        // Logarithmisch: -60 dB bis 0 dB.
        let amount = max(0, min(1, (20 * log10(max(model.level, 0.000_1)) + 60) / 60))
        Capsule().fill(Color.line)
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .leading) { Capsule().fill(Color.success).frame(width: size.width * amount) }
            .accessibilityHidden(true)
    }
}
