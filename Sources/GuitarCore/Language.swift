import Foundation
import Observation

/// Sprache der Oberfläche und der Lektionen. Beobachtbar, damit Ansichten beim Umschalten sofort neu zeichnen.
public enum Language: String, CaseIterable, Sendable {
    case de, en

    @Observable final class Store { var value = Language.de }
    private static let store = Store()

    /// Deutsch, bis die App die Sprache setzt. So sind auch die Tests unabhängig vom System.
    public static var current: Language {
        get { store.value }
        set { store.value = newValue }
    }

    /// Deutsch auf deutschen Systemen, sonst Englisch.
    public static var system: Language { Locale.preferredLanguages.first?.hasPrefix("de") == true ? .de : .en }
}

/// Text (oder Liste von Texten) in der aktuellen Sprache, für alles, was direkt angezeigt wird.
public func tr<Value>(_ de: @autoclosure () -> Value, _ en: @autoclosure () -> Value) -> Value { Language.current == .de ? de() : en() }

/// Gespeicherter Text in beiden Sprachen, für Lektionen, Songs und Griffe.
public struct Localized: Hashable, Sendable {
    public let de: String
    public let en: String

    public init(_ de: String, _ en: String) {
        self.de = de
        self.en = en
    }

    /// In beiden Sprachen gleich, etwa Namen aus einer Datei.
    public init(_ both: String) { self.init(both, both) }

    public var text: String { tr(de, en) }
}

/// Gleiche Texte liegen als einfache Zeichenkette in der Datei. So bleiben früher importierte Songs lesbar.
extension Localized: Codable {
    private enum CodingKeys: String, CodingKey { case de, en }

    public init(from decoder: Decoder) throws {
        if let both = try? decoder.singleValueContainer().decode(String.self) {
            self.init(both)
        } else {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            self.init(try values.decode(String.self, forKey: .de), try values.decode(String.self, forKey: .en))
        }
    }

    public func encode(to encoder: Encoder) throws {
        if de == en {
            var value = encoder.singleValueContainer()
            try value.encode(de)
        } else {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(de, forKey: .de)
            try values.encode(en, forKey: .en)
        }
    }
}
