import Foundation

/// Liedtexte zum Eintragen. Ohne Text zeigt die App nur die Melodie, das Lied lässt sich trotzdem spielen.
///
/// So geht es: je Lied und Sprache eine Textzeile pro Zeile der Melodie in `SongBook`, eine Silbe je Ton.
/// - Leerzeichen trennen Wörter, „-“ trennt Silben: `La-la la`
/// - `_` hält die vorige Silbe über einen weiteren Ton
/// - `~` legt zwei Silben auf einen Ton: `la~la`
///
/// `swift test --filter SongBookTests` meldet Zeilen, in denen die Zahl der Silben nicht zu den Tönen passt.
/// Nur Texte eintragen, deren Rechte frei sind, auch bei Übersetzungen.
public enum Lyrics {
    /// Töne je Zeile stehen als Hilfe daneben.
    static let texts: [String: Localized] = [
        "b-jakob": Localized("", ""),      // 8, 6, 12, 6
        "b-augustin": Localized("", ""),   // 13, 11, 12, 11
        "b-haenschen": Localized("", ""),  // 6, 7, 6, 5, 7, 7, 6, 5
        "b-sailor": Localized("", ""),     // 10, 10, 10, 6, 7, 7, 7, 6
        "b-twinkle": Localized("", ""),    // 7, 7, 7, 7, 7, 7
        "b-saints": Localized("", ""),     // 4, 4, 8, 9, 7
        "b-gedanken": Localized("", ""),   // 7, 6, 6, 6, 6, 6, 6, 7
        "b-tannenbaum": Localized("", ""), // 8, 7, 8, 8, 8, 7
        "b-grace": Localized("", ""),      // 9, 7, 9, 7
        "b-stille": Localized("", ""),     // 8, 6, 9, 9, 7, 7
    ]

    /// Silben je Zeile in der eingestellten Sprache, nil ohne Text oder wenn er nicht zur Melodie passt.
    public static func syllables(for song: SingAlong) -> [[String]]? {
        texts[song.id].flatMap { parse($0.text, phrases: song.phrases) }
    }

    static func parse(_ text: String, phrases: [SingAlong.Phrase]) -> [[String]]? {
        let lines = text.split(separator: "\n").map { line in
            line.split(separator: " ").flatMap { word -> [String] in
                let parts = word.split(separator: "-")
                return parts.enumerated().map { index, part in
                    part == "_" ? "" : part.replacingOccurrences(of: "~", with: " ") + (index + 1 < parts.count ? "-" : "")
                }
            }
        }
        guard lines.map(\.count) == phrases.map(\.tones.count) else { return nil }
        return lines
    }
}
