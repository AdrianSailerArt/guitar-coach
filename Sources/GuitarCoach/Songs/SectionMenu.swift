import GuitarCore
import SwiftUI

/// Ganzer Song oder nur ein Abschnitt, daneben die Übersicht aller Griffe.
struct SectionMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let song = model.lesson?.song {
            HStack(spacing: 8) {
                Picker(tr("Abschnitt", "Section"), selection: Binding(get: { model.section }, set: { model.select(section: $0) })) {
                    Text(tr("Ganzer Song", "Whole song")).tag(Int?.none)
                    Divider()
                    ForEach(song.sections.indices, id: \.self) { Text(song.sections[$0].title).tag(Int?.some($0)) }
                }
                .font(.bodyText)
                .foregroundStyle(Color.fg)
                .fixedSize()
                UiButton(title: tr("Griffe", "Chords"), icon: "square.grid.3x3", kind: .quiet) { model.openGrips() }
                    .help(tr("Alle Griffe des Songs anzeigen", "Show all chords in this song"))
            }
        }
    }
}
