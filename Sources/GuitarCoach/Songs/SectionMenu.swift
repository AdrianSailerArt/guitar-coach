import GuitarCore
import SwiftUI

/// Ganzer Song oder nur ein Abschnitt.
struct SectionMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let song = model.lesson?.song {
            Picker(tr("Abschnitt", "Section"), selection: Binding(get: { model.section }, set: { model.select(section: $0) })) {
                Text(tr("Ganzer Song", "Whole song")).tag(Int?.none)
                Divider()
                ForEach(song.sections.indices, id: \.self) { Text(song.sections[$0].title).tag(Int?.some($0)) }
            }
            .font(.bodyText)
            .foregroundStyle(Color.fg)
            .fixedSize()
        }
    }
}
