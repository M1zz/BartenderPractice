import XCTest
@testable import BartenderPractice

final class ExamPlanTests: XCTestCase {
    private let calendar = Calendar.current
    private func day(_ d: Int, hour: Int = 0) -> Date { calendar.date(from: DateComponents(year: 2027, month: 3, day: d, hour: hour))! }

    func testDaysLeft() {
        let plan = ExamPlan(examDay: day(20, hour: 15))
        XCTAssertEqual(plan.daysLeft(on: day(8, hour: 23)), 12)
        XCTAssertEqual(plan.daysLeft(on: day(20)), 0)
        XCTAssertNil(plan.daysLeft(on: day(21)))
        XCTAssertNil(ExamPlan().daysLeft(on: day(8)))
    }

    /// 40일이면 시험 레시피 40가지를 한 번씩 다 만난다.
    func testEveryRecipeComesUpOnceInFortyDays() {
        let ids = (0..<CocktailData.all.count).map { ExamPlan.cocktail(on: calendar.date(byAdding: .day, value: $0, to: day(1))!).id }
        XCTAssertEqual(Set(ids).count, CocktailData.all.count)
    }

    /// 알림은 시험 날까지만, 지난 시각은 건너뛴다.
    func testRemindersStopAtExamDay() {
        let items = StudyReminder.items(plan: ExamPlan(examDay: day(11), reminderMinute: 20 * 60), now: day(8, hour: 21))
        XCTAssertEqual(items.map(\.date), [day(9, hour: 20), day(10, hour: 20), day(11, hour: 20)])
        XCTAssertTrue(StudyReminder.items(plan: ExamPlan(), now: day(8)).isEmpty)
        XCTAssertEqual(StudyReminder.items(plan: ExamPlan(reminderMinute: 60), now: day(8)).count, 30)
    }
}
