import SwiftUI
import UserNotifications
import WidgetKit

/// 매일 연습 알림: 날마다 그날의 칵테일을 물어본다. 시험 날까지, 길게는 30일 치를 걸어 두고 앱을 열 때마다 새로 건다.
enum StudyReminder {
    struct Item: Equatable { let date: Date; let title: String; let cocktail: Cocktail }
    private static let prefix = "study."

    static func items(plan: ExamPlan, now: Date = .now, calendar: Calendar = .current) -> [Item] {
        guard let minute = plan.reminderMinute else { return [] }
        return (0..<30).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                  let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day), date > now else { return nil }
            let left = plan.daysLeft(on: day, calendar: calendar)
            if let examDay = plan.examDay, left == nil, examDay < date { return nil }   // 시험이 끝났다
            let title = left.map { $0 == 0 ? String(localized: "오늘이 시험 날이에요") : String(localized: "시험까지 \($0)일") } ?? String(localized: "오늘의 칵테일")
            return Item(date: date, title: title, cocktail: ExamPlan.cocktail(on: day, calendar: calendar))
        }
    }

    static func reschedule(_ plan: ExamPlan = .load()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        for item in items(plan: plan) {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = String(localized: "\(item.cocktail.displayName), 잔과 재료가 떠오르나요?")
            content.sound = .default
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
            try? await center.add(UNNotificationRequest(identifier: prefix + "\(when.year!)-\(when.month!)-\(when.day!)", content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}

/// 설정 맨 위: 시험 날짜와 매일 연습 알림.
struct ExamPlanSection: View {
    @State private var plan = ExamPlan.load()
    @State private var isDenied = false

    var body: some View {
        Section {
            Toggle("시험 날짜", isOn: Binding(get: { plan.examDay != nil }, set: { plan.examDay = $0 ? Calendar.current.date(byAdding: .day, value: 30, to: .now) : nil }))
            if let day = plan.examDay {
                DatePicker("시험 날", selection: Binding(get: { day }, set: { plan.examDay = $0 }), displayedComponents: .date)
            }
            Toggle("매일 연습 알림", isOn: Binding(get: { plan.reminderMinute != nil }, set: turnReminder))
            if let minute = plan.reminderMinute {
                DatePicker("알림 시각", selection: Binding(get: {
                    Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now
                }, set: {
                    let time = Calendar.current.dateComponents([.hour, .minute], from: $0)
                    plan.reminderMinute = (time.hour ?? 20) * 60 + (time.minute ?? 0)
                }), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("시험 준비")
        } footer: {
            Text(isDenied ? "알림이 꺼져 있어요. 아이폰 설정에서 켜 주세요." : "남은 날과 오늘의 칵테일을 위젯과 알림으로 알려 드려요.")
        }
        .onChange(of: plan) { _, plan in
            plan.save()
            WidgetCenter.shared.reloadAllTimelines()
            Task { await StudyReminder.reschedule(plan) }
        }
    }

    private func turnReminder(_ on: Bool) {
        guard on else { plan.reminderMinute = nil; return }
        Task {
            let allowed = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true
            isDenied = !allowed
            if allowed { plan.reminderMinute = 20 * 60 }
        }
    }
}
