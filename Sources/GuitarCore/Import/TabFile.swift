import Foundation

public enum TabImportError: Error, Equatable, LocalizedError {
    case oldGuitarPro, unknownFormat, damaged, noGuitar

    public var errorDescription: String? {
        switch self {
        case .oldGuitarPro: tr("Dieses ältere Guitar-Pro-Format kann ich nicht lesen. Öffne die Datei in Guitar Pro oder MuseScore und exportiere sie als MusicXML.", "I can’t read this older Guitar Pro format. Open the file in Guitar Pro or MuseScore and export it as MusicXML.")
        case .unknownFormat: tr("Dieses Format kenne ich nicht. Möglich sind Guitar Pro 7 und 8 (.gp) sowie MusicXML (.musicxml, .mxl, .xml).", "I don’t know this format. You can use Guitar Pro 7 and 8 (.gp) or MusicXML (.musicxml, .mxl, .xml).")
        case .damaged: tr("Die Datei ist beschädigt oder enthält keine Noten.", "The file is damaged or contains no notes.")
        case .noGuitar: tr("In der Datei ist keine Gitarrenspur mit Noten.", "The file has no guitar track with notes.")
        }
    }
}

struct TabNote {
    /// Saite ab der tiefsten, nil = nur die Tonhöhe ist bekannt.
    var string: Int?
    var fret = 0
    var midi = 0
    /// Übergebunden, wird also nicht neu angeschlagen.
    var isTied = false
}

struct TabEvent {
    /// Viertel ab Taktbeginn.
    var start: Double
    var beats: Double
    var notes: [TabNote]
}

struct TabBar {
    var beats = 4.0
    var section: String?
    var startsRepeat = false
    /// Wie oft der Teil insgesamt klingt, nil = hier endet keine Wiederholung.
    var plays: Int?
    /// Nummern der Klammern, in denen dieser Takt gespielt wird. Leer = immer.
    var endings: Set<Int> = []
    var events: [TabEvent] = []
}

public struct TabTrack: Identifiable, Sendable {
    public let id: Int
    public let name: String
    /// Leere Saiten ab der tiefsten.
    let tuning: [Int]
    let bars: [TabBar]

    public var noteCount: Int { bars.reduce(0) { $0 + $1.events.reduce(0) { $0 + $1.notes.filter { !$0.isTied }.count } } }
    /// Sechs bis acht Saiten in Gitarrenlage. Schließt Bass und Schlagzeug aus.
    var isGuitar: Bool { (6...8).contains(tuning.count) && (50...70).contains(tuning.last ?? 0) && noteCount > 0 }
}

/// Eine gelesene Tab-Datei mit allen Gitarrenspuren.
public struct TabFile: Sendable {
    public let title: String
    public let artist: String
    public let tempo: Double
    public let tracks: [TabTrack]

    public init(data: Data, fileName: String) throws {
        let name = fileName as NSString
        let file: TabFile
        switch name.pathExtension.lowercased() {
        case "gp":
            // Guitar Pro 7 und 8. Ältere Dateien mit gleicher Endung sind kein ZIP.
            guard let zip = ZipReader(data) else { throw TabImportError.oldGuitarPro }
            guard let score = zip.names.first(where: { $0.hasSuffix("score.gpif") }).flatMap(zip.file) else { throw TabImportError.damaged }
            file = try GuitarProReader.read(score)
        case "gp3", "gp4", "gp5", "gpx", "gtp": throw TabImportError.oldGuitarPro
        case "musicxml", "xml": file = try MusicXMLReader.read(data)
        case "mxl":
            guard let zip = ZipReader(data) else { throw TabImportError.damaged }
            let named = zip.file("META-INF/container.xml").flatMap { try? XMLReading.root($0) }?
                .first("rootfiles")?.first("rootfile")?.attribute(forName: "full-path")?.stringValue
            guard let path = named ?? zip.names.first(where: { !$0.hasPrefix("META-INF") && $0.hasSuffix("xml") }),
                  let content = zip.file(path) else { throw TabImportError.damaged }
            file = try MusicXMLReader.read(content)
        default: throw TabImportError.unknownFormat
        }
        self.init(title: file.title.isEmpty ? name.deletingPathExtension : file.title, artist: file.artist, tempo: file.tempo,
                  tracks: file.tracks.filter(\.isGuitar))
        if tracks.isEmpty { throw TabImportError.noGuitar }
    }

    init(title: String, artist: String, tempo: Double, tracks: [TabTrack]) {
        self.title = title
        self.artist = artist
        self.tempo = tempo
        self.tracks = tracks
    }
}

extension TabNote: Sendable {}
extension TabEvent: Sendable {}
extension TabBar: Sendable {}

enum XMLReading {
    static func root(_ data: Data) throws -> XMLElement {
        guard let document = try? XMLDocument(data: data, options: [.nodeLoadExternalEntitiesNever]), let root = document.rootElement() else {
            throw TabImportError.damaged
        }
        return root
    }
}

extension XMLElement {
    func first(_ name: String) -> XMLElement? { elements(forName: name).first }
    func text(_ name: String) -> String? {
        first(name)?.stringValue.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
    }
    func number(_ name: String) -> Double? { text(name).flatMap(Double.init) }
    func integers(_ name: String) -> [Int] { (text(name) ?? "").split(whereSeparator: \.isWhitespace).compactMap { Int($0) } }
    func value(_ attribute: String) -> String? { self.attribute(forName: attribute)?.stringValue }
}
