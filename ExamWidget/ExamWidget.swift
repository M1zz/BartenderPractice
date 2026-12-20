//
//  ExamWidget.swift
//
//  홈 · 잠금 화면: 시험까지 남은 날과 오늘의 칵테일. 누르면 그 칵테일 연습이 열린다. 무료.
//  답(재료 · 용량)은 일부러 안 보인다. 떠올려 보고 앱에서 맞춰 본다.
//

import SwiftUI
import WidgetKit

struct ExamEntry: TimelineEntry {
    let date: Date
    let daysLeft: Int?
    let cocktail: Cocktail
}

struct ExamProvider: TimelineProvider {
    private func entry(_ date: Date) -> ExamEntry {
        ExamEntry(date: date, daysLeft: ExamPlan.load().daysLeft(on: date), cocktail: ExamPlan.cocktail(on: date))
    }

    func placeholder(in context: Context) -> ExamEntry { entry(.now) }
    func getSnapshot(in context: Context, completion: @escaping (ExamEntry) -> Void) { completion(entry(.now)) }

    /// 자정마다 한 잔씩, 일주일 치.
    func getTimeline(in context: Context, completion: @escaping (Timeline<ExamEntry>) -> Void) {
        let today = Calendar.current.startOfDay(for: .now)
        let next = (1...7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }.map(entry)
        completion(Timeline(entries: [entry(.now)] + next, policy: .atEnd))
    }
}

struct ExamWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ExamEntry

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(.background, for: .widget)
            .widgetURL(ExamPlan.todayURL)
    }

    @ViewBuilder private var content: some View {
        if family == .accessoryRectangular {
            VStack(alignment: .leading, spacing: 0) {
                title.font(.caption).widgetAccentable()
                Text(entry.cocktail.displayName).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                title.font(entry.daysLeft == nil ? .subheadline.weight(.semibold) : .title2.bold())
                Spacer(minLength: 0)
                Text(entry.cocktail.displayName).font(.title3.bold()).lineLimit(2).minimumScaleFactor(0.7)
                Text("잔과 재료가 떠오르나요?").font(.caption).foregroundStyle(.secondary).lineLimit(2).minimumScaleFactor(0.8)
            }
        }
    }

    private var title: Text {
        entry.daysLeft.map { Text(verbatim: ExamPlan.badge(daysLeft: $0)) } ?? Text("오늘의 칵테일")
    }
}

@main
struct ExamWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ExamWidget", provider: ExamProvider()) { ExamWidgetView(entry: $0) }
            .configurationDisplayName("오늘의 칵테일")
            .description("시험까지 남은 날과 오늘 외울 칵테일 한 잔을 보여 줘요.")
            .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
