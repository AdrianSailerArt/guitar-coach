import GuitarCore
import SwiftUI

/// Importierte Songs mit Import-Knopf, Leerzustand und Löschen.
struct ImportedSongsCard: View {
    @Environment(AppModel.self) private var model
    @State private var songToDelete: Song?

    var body: some View {
        MenuCard(title: "Meine Songs", ring: nil) {
            UiButton(title: "Importieren", icon: "square.and.arrow.down") { model.isChoosingFile = true }
        } content: {
            if model.imported.isEmpty {
                Text("Importiere eine Tab-Datei oder ziehe sie ins Fenster: Guitar Pro 7 und 8 (.gp) oder MusicXML.")
                    .font(.bodyText).foregroundStyle(Color.fgMuted).fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 2) {
                    ForEach(model.imported) { song in
                        HStack(spacing: 4) {
                            LessonRow(lesson: song.lesson)
                            Button { songToDelete = song } label: {
                                Image(systemName: "trash").font(.bodyText).foregroundStyle(Color.fgMuted).frame(width: 30, height: 30).contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(song.title) löschen")
                            .help("Song löschen")
                        }
                    }
                }
            }
        }
        .confirmationDialog("„\(songToDelete?.title ?? "")“ löschen?", isPresented: Binding(get: { songToDelete != nil }, set: { if !$0 { songToDelete = nil } }),
                            presenting: songToDelete) { song in
            Button("Löschen", role: .destructive) { model.delete(song) }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Der Song verschwindet aus der App. Deine ursprüngliche Tab-Datei bleibt erhalten.")
        }
    }
}
