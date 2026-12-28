import Foundation
import GuitarCore

/// Importierte Songs liegen nur auf diesem Mac, je Song eine Datei in „Application Support“.
struct SongLibrary {
    private let folder = URL.applicationSupportDirectory.appending(path: "Gitarrenlehrer/Songs")

    func load() -> [Song] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .compactMap { try? JSONDecoder().decode(Song.self, from: Data(contentsOf: $0)) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    func save(_ song: Song) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(song).write(to: file(song), options: .atomic)
    }

    func delete(_ song: Song) throws { try FileManager.default.removeItem(at: file(song)) }

    private func file(_ song: Song) -> URL { folder.appending(path: "\(song.id).json") }
}
