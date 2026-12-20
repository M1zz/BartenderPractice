import Foundation

/// 시험 날짜와 매일 연습 알림 시각. 앱이 적고 위젯이 읽는다.
struct ExamPlan: Codable, Equatable {
    var examDay: Date?
    /// 자정부터 몇 분. 없으면 알림을 안 보낸다.
    var reminderMinute: Int?

    static let groupID = "group.com.leeo.BartenderPractice"
    private static let key = "exam.plan.v1"
    private static var defaults: UserDefaults { UserDefaults(suiteName: groupID) ?? .standard }

    static func load(from defaults: UserDefaults? = nil) -> ExamPlan {
        (defaults ?? Self.defaults).data(forKey: key).flatMap { try? JSONDecoder().decode(ExamPlan.self, from: $0) } ?? ExamPlan()
    }

    func save(to defaults: UserDefaults? = nil) {
        (defaults ?? Self.defaults).set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    /// 시험까지 남은 날. 시험 날은 0, 지났거나 안 정했으면 nil.
    func daysLeft(on day: Date, calendar: Calendar = .current) -> Int? {
        guard let examDay else { return nil }
        let left = calendar.dateComponents([.day], from: calendar.startOfDay(for: day), to: calendar.startOfDay(for: examDay)).day ?? -1
        return left >= 0 ? left : nil
    }

    /// 오늘의 칵테일. 날마다 하나씩, 40일이면 시험 레시피를 다 돈다. 베이스가 이어지지 않게 17잔씩 건너뛴다.
    static func cocktail(on day: Date, calendar: Calendar = .current) -> Cocktail {
        let all = CocktailData.all
        let number = calendar.dateComponents([.day], from: calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!,
                                             to: calendar.startOfDay(for: day)).day ?? 0
        return all[((number * 17) % all.count + all.count) % all.count]
    }

    /// 위젯이 여는 주소. 누르면 오늘의 칵테일 연습이 열린다.
    static let todayURL = URL(string: "bartenderpractice://today")!
}

extension ExamPlan {
    /// "D-12" · "D-Day"
    static func badge(daysLeft: Int) -> String { daysLeft == 0 ? "D-Day" : "D-\(daysLeft)" }
}
