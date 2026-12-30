import GuitarCore
import SwiftUI

/// Nach dem Einlesen: Welche Gitarre willst du spielen?
struct TrackPicker: View {
    @Environment(AppModel.self) private var model
    let file: TabFile

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(file.title).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                Text(tr("Welche Gitarrenspur willst du lernen?", "Which guitar track do you want to learn?")).font(.lead).foregroundStyle(Color.fgMuted)
            }
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(file.tracks) { track in
                        Button { model.add(track, from: file) } label: {
                            HStack {
                                Text(track.name).font(.heading).foregroundStyle(Color.fg)
                                Spacer()
                                Text(track.noteCount == 1 ? tr("1 Ton", "1 note") : tr("\(track.noteCount) Töne", "\(track.noteCount) notes")).font(.meta).foregroundStyle(Color.fgMuted)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Color.surface, in: .rect(cornerRadius: 12))
                            .contentShape(.rect(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            HStack {
                Spacer()
                UiButton(title: tr("Abbrechen", "Cancel"), icon: "xmark") { model.pendingImport = nil }.keyboardShortcut(.cancelAction)
            }
        }
        .padding(28)
        .frame(width: 520, height: min(560, 210 + CGFloat(file.tracks.count) * 52))
        .background(Color.bg)
        .preferredColorScheme(.dark)
    }
}
