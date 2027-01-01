import GuitarCore
import SwiftUI

/// Tagesziel, Verlauf und was sich zu wiederholen lohnt, liegt über der ganzen App.
struct ProgressOverview: View {
    @Environment(AppModel.self) private var model
    @State private var range = 7

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text(tr("Dein Fortschritt", "Your progress")).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                Spacer()
                UiButton(title: tr("Schließen", "Close"), icon: "xmark") { model.closeProgress() }.keyboardShortcut(.cancelAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    HStack(alignment: .top, spacing: 20) {
                        today.frame(width: 380)
                        history
                    }
                    .frame(height: 290)
                    reviews
                }
                .padding(.bottom, 36)
            }
        }
        .padding(EdgeInsets(top: 44, leading: 36, bottom: 0, trailing: 36))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
        .accessibilityAddTraits(.isModal)
    }

    private var today: some View {
        @Bindable var model = model
        return panel {
            title(tr("Heute", "Today"))
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(model.minutesToday)").font(.display).monospacedDigit().foregroundStyle(model.minutesToday >= model.dailyGoal ? Color.success : .fg)
                Text(tr("von \(model.dailyGoal) Minuten", "of \(model.dailyGoal) minutes")).font(.next).foregroundStyle(Color.fgMuted)
            }
            .accessibilityElement(children: .combine)
            ProgressLine(value: model.goalShare, track: .line).clipShape(.capsule)
            Text(tr("Es zählt nur die Zeit, in der du spielst.", "Only the time you spend playing counts.")).font(.bodyText).foregroundStyle(Color.fgMuted)
            Spacer(minLength: 0)
            Text(tr("Tagesziel in Minuten", "Daily goal in minutes")).font(.heading).foregroundStyle(Color.fg)
            UiSegment(label: tr("Tagesziel in Minuten", "Daily goal in minutes"), options: PracticeLog.goals.map { ($0, "\($0)") }, selection: $model.dailyGoal)
        }
    }

    private var history: some View {
        let days = model.log.days(range, until: .now)
        let active = days.count { $0.minutes > 0 }
        return panel {
            HStack {
                title(tr("Verlauf", "History"))
                Spacer()
                UiSegment(label: tr("Zeitraum", "Period"), options: [(7, tr("7 Tage", "7 days")), (30, tr("30 Tage", "30 days"))], selection: $range)
            }
            if model.log.isEmpty {
                Text(tr("Noch nichts aufgezeichnet. Spiel eine Lektion, dann erscheint hier deine Übungszeit.",
                        "Nothing here yet. Play a lesson and your practice time will show up here."))
                    .font(.bodyText).foregroundStyle(Color.fgMuted).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            } else {
                HStack(spacing: 8) {
                    Text(tr("An \(active) von \(range) Tagen geübt, zusammen \(days.map(\.minutes).reduce(0, +)) Minuten",
                            "Practised on \(active) of \(range) days, \(days.map(\.minutes).reduce(0, +)) minutes in total"))
                        .font(.bodyText).foregroundStyle(Color.fg)
                    Spacer(minLength: 12)
                    // Über dem Diagramm, darin würde die Beschriftung Balken verdecken.
                    Path { $0.move(to: CGPoint(x: 0, y: 1)); $0.addLine(to: CGPoint(x: 24, y: 1)) }
                        .stroke(Color.fg, style: StrokeStyle(lineWidth: 1, dash: [4, 4])).frame(width: 24, height: 2).accessibilityHidden(true)
                    Text(tr("Ziel \(model.dailyGoal)", "Goal \(model.dailyGoal)")).font(.meta).foregroundStyle(Color.fg)
                }
                PracticeChart(days: days, goal: model.dailyGoal)
            }
        }
    }

    private var reviews: some View {
        let reviews = model.reviews
        return VStack(alignment: .leading, spacing: 8) {
            title(tr("Lohnt sich zu wiederholen", "Worth another go"))
            if reviews.isEmpty {
                Text(tr("Gerade nichts. Hier stehen Lektionen mit übersprungenen oder wackligen Stellen und solche, die du länger nicht gespielt hast.",
                        "Nothing right now. Lessons with skipped or shaky parts show up here, and those you haven’t played for a while."))
                    .font(.bodyText).foregroundStyle(Color.fgMuted).fixedSize(horizontal: false, vertical: true)
                if let next = model.nextLesson {
                    UiButton(title: tr("Weiter: \(next.title)", "Next: \(next.title)"), icon: "arrow.right") { model.open(.lesson(next.id)) }.padding(.top, 6)
                }
            }
            ForEach(reviews, id: \.lesson.id) { ReviewRow(lesson: $0.lesson, reason: $0.reason) }
        }
    }

    private func title(_ text: String) -> some View { Text(text).font(.heading).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader) }

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content)
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.line) }
    }
}

private struct ReviewRow: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson
    let reason: PracticeLog.ReviewReason

    var body: some View {
        HStack(spacing: 14) {
            Text(lesson.title).font(.bodyText).foregroundStyle(Color.fg).lineLimit(1)
            tag
            Spacer(minLength: 12)
            UiButton(title: tr("Üben", "Practise"), icon: "arrow.right") { model.review(lesson) }
                .accessibilityLabel(tr("\(lesson.title) üben", "Practise \(lesson.title)"))
        }
        .padding(.vertical, 5)
        .overlay(alignment: .top) { Color.line.frame(height: 1) }
    }

    private var tag: StatusTag {
        switch reason {
        case .skipped: StatusTag(text: tr("Stellen übersprungen", "Parts skipped"), color: .warning)
        case .mistakes: StatusTag(text: tr("Noch wacklig", "Still shaky"), color: .warning)
        case .longAgo: StatusTag(text: tr("Länger nicht gespielt", "Not played for a while"), color: .fgMuted)
        }
    }
}
