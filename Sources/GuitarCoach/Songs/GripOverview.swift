import GuitarCore
import SwiftUI

/// Alle Akkorde eines Songs nach Abschnitt, liegt über der ganzen App. Ein Klick spielt den Griff vor.
struct GripOverview: View {
    @Environment(AppModel.self) private var model
    let song: Song

    var body: some View {
        let sections = song.sections.map { (title: $0.title, chords: $0.chords) }
        VStack(alignment: .leading, spacing: 20) {
            header
            if model.playbackFailed { Notice(tone: .danger, text: tr("Vorspielen klappt nicht. Prüfe die Tonausgabe des Mac.", "Playback isn’t working. Check your Mac’s sound output."), font: .bodyText) }
            if sections.allSatisfy(\.chords.isEmpty) {
                noChords
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 32) {
                        ForEach(sections.indices, id: \.self) { GripSection(title: sections[$0].title, chords: sections[$0].chords) }
                    }
                    .padding(.bottom, 36)
                }
            }
        }
        .padding(EdgeInsets(top: 44, leading: 36, bottom: 0, trailing: 36))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
        .accessibilityAddTraits(.isModal)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("Griffe: \(song.title)", "Chords: \(song.title)")).font(.headline1).foregroundStyle(Color.fg)
                    .lineLimit(1).accessibilityAddTraits(.isHeader)
                Text(tr("Klicke auf einen Griff, um ihn zu hören.", "Click a chord to hear it.")).font(.bodyText).foregroundStyle(Color.fgMuted)
            }
            Spacer()
            UiButton(title: tr("Schließen", "Close"), icon: "xmark") { model.closeGrips() }.keyboardShortcut(.cancelAction)
        }
    }

    private var noChords: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("Keine Akkorde", "No chords")).font(.heading).foregroundStyle(Color.fg)
            Text(tr("Dieser Song besteht nur aus Einzeltönen. Beim Üben siehst du zu jedem Ton den passenden Finger.",
                    "This song only has single notes. While practising, you’ll see the right finger for each one."))
                .font(.bodyText).foregroundStyle(Color.fgMuted)
        }
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct GripSection: View {
    let title: String
    let chords: [ChordShape]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.heading).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            if chords.isEmpty {
                Text(tr("Nur Einzeltöne", "Single notes only")).font(.bodyText).foregroundStyle(Color.fgMuted)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 200, maximum: 240), spacing: 16)], alignment: .leading, spacing: 16) {
                    ForEach(chords) { GripTile(shape: $0) }
                }
            }
        }
    }
}

private struct GripTile: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let shape: ChordShape

    var body: some View {
        let grip = Grip(.chord(shape))
        let isPlaying = model.playingGrip == shape
        Button { model.playGrip(shape) } label: {
            GripPreview(grip: grip, leftHanded: model.leftHanded, showsHand: false)
                .frame(height: 184)
                .padding(16)
                .background(Color.surface, in: .rect(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isPlaying || isHovered ? Color.fg : .line, lineWidth: isPlaying ? 2 : 1) }
                .overlay(alignment: .topTrailing) {
                    Image(systemName: isPlaying ? "speaker.wave.2.fill" : "play.fill").font(.label)
                        .foregroundStyle(isPlaying || isHovered ? Color.fg : .fgMuted).padding(16)
                }
                .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.steady)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(grip.spoken)
        .accessibilityHint(tr("Spielt den Griff vor", "Plays the chord"))
        .accessibilityAction { model.playGrip(shape) }
    }
}
