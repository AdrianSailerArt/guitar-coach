import Charts
import GuitarCore
import SwiftUI

/// Geübte Minuten je Tag, die Linie zeigt das Tagesziel.
struct PracticeChart: View {
    let days: [PracticeLog.Day]
    let goal: Int

    var body: some View {
        let locale = Locale(identifier: Language.current.rawValue)
        let minutes = tr("Minuten", "Minutes")
        Chart {
            ForEach(days) { day in
                BarMark(x: .value(tr("Tag", "Day"), day.date, unit: .day), y: .value(minutes, day.minutes), width: .ratio(0.6))
                    .foregroundStyle(day.minutes >= goal ? Color.success : .fgMuted)
                    .cornerRadius(4)
                    .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale)))
                    .accessibilityValue(tr("\(day.minutes) Minuten", "\(day.minutes) minutes"))
            }
            RuleMark(y: .value(tr("Tagesziel", "Daily goal"), goal))
                .foregroundStyle(Color.fg).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .accessibilityHidden(true)
        }
        .chartYScale(domain: 0...Double(max(goal, days.map(\.minutes).max() ?? 0)) * 1.25)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: days.count > 7 ? 5 : 1)) { _ in
                AxisValueLabel(format: days.count > 7 ? .dateTime.day().month(.defaultDigits).locale(locale) : .dateTime.weekday(.abbreviated).locale(locale), centered: true)
                    .font(.meta).foregroundStyle(Color.fgMuted)
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(Color.line)
                AxisValueLabel().font(.meta).foregroundStyle(Color.fgMuted)
            }
        }
    }
}
