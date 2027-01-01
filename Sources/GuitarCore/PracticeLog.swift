import Foundation

/// Übungszeit je Tag und der letzte Stand jeder Lektion.
public struct PracticeLog: Codable, Equatable, Sendable {
    public struct Record: Codable, Equatable, Sendable {
        public var lastPracticed: Date
        /// Anteile der letzten Runde, 0…1.
        public var skipped: Double
        public var mistakes: Double
        /// Mindestens einmal ohne Überspringen gespielt.
        public var isMastered: Bool
    }

    public struct Day: Identifiable, Equatable, Sendable {
        public let date: Date
        public let minutes: Int
        public var id: Date { date }
    }

    public enum ReviewReason: Int, Sendable { case skipped, mistakes, longAgo }

    public struct Review: Equatable, Sendable {
        public let id: String
        public let reason: ReviewReason
    }

    public static let goals = [5, 10, 15, 20, 30]
    /// Längere Lücken zwischen zwei Anschlägen sind Pausen und zählen nicht.
    static let longestGap = 15.0
    /// Ab diesem Anteil falscher Schritte lohnt sich eine Wiederholung.
    static let shakyShare = 1.0 / 3
    static let restDays = 7

    /// Sekunden je Tag, Schlüssel „2027-01-31“.
    private var seconds: [String: Double] = [:]
    private var records: [String: Record] = [:]

    public init() {}

    public mutating func addPractice(_ duration: Double, on date: Date, calendar: Calendar = .current) {
        seconds[Self.key(date, calendar), default: 0] += duration
    }

    public func minutes(on date: Date, calendar: Calendar = .current) -> Int {
        Int((seconds[Self.key(date, calendar)] ?? 0) / 60)
    }

    /// Die letzten Tage bis einschließlich `date`, der älteste zuerst.
    public func days(_ count: Int, until date: Date, calendar: Calendar = .current) -> [Day] {
        let today = calendar.startOfDay(for: date)
        return (0..<count).reversed().compactMap { back in
            calendar.date(byAdding: .day, value: -back, to: today).map { Day(date: $0, minutes: minutes(on: $0, calendar: calendar)) }
        }
    }

    public var isEmpty: Bool { seconds.values.allSatisfy { $0 < 60 } }

    /// `wasCompleted`: Vor dieser Version erledigte Lektionen haben noch keinen Eintrag und behalten ihren Haken.
    public mutating func finish(_ id: String, steps: Int, skipped: Int, mistakes: Int, wasCompleted: Bool, on date: Date) {
        let total = Double(max(1, steps))
        records[id] = Record(lastPracticed: date, skipped: Double(skipped) / total, mistakes: Double(mistakes) / total,
                             isMastered: skipped == 0 || (records[id]?.isMastered ?? wasCompleted))
    }

    public func isMastered(_ id: String, completed: Set<String>) -> Bool { completed.contains(id) && records[id]?.isMastered != false }

    public mutating func forget(_ id: String) { records[id] = nil }

    /// Was sich zu wiederholen lohnt: erst Übersprungenes, dann Wackliges, dann lange nicht Gespieltes.
    public func reviews(on date: Date, calendar: Calendar = .current) -> [Review] {
        records.compactMap { id, record -> (review: Review, last: Date)? in
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: record.lastPracticed), to: calendar.startOfDay(for: date)).day ?? 0
            let reason: ReviewReason? = record.skipped > 0 ? .skipped : record.mistakes >= Self.shakyShare ? .mistakes : days >= Self.restDays ? .longAgo : nil
            return reason.map { (Review(id: id, reason: $0), record.lastPracticed) }
        }
        .sorted { ($0.review.reason.rawValue, $0.last, $0.review.id) < ($1.review.reason.rawValue, $1.last, $1.review.id) }
        .map(\.review)
    }

    private static func key(_ date: Date, _ calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// Misst echte Spielzeit: nur die Zeit zwischen Anschlägen, die nah beieinander liegen.
public struct PracticeClock: Sendable {
    private var last: Double?

    public init() {}

    /// Sekunden, die seit dem letzten Anschlag als Üben zählen.
    public mutating func strike(at time: Double) -> Double {
        defer { last = time }
        guard let last, time > last, time - last <= PracticeLog.longestGap else { return 0 }
        return time - last
    }
}
