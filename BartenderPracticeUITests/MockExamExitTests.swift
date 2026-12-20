import XCTest

/// 모의고사는 시작한 뒤에도 첫 잔에서 홈으로 나갈 수 있어야 한다(QA 12-16: 나갈 길이 없어 7분을 기다려야 했다).
@MainActor
final class MockExamExitTests: XCTestCase {
    func testMockExamCanBeLeftFromTheFirstDrink() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITesting", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR",
                               "-leeo.engagement.installDate", "<date>2099-01-01T00:00:00Z</date>"]
        app.launch()

        let exam = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "모의고사")).firstMatch
        XCTAssertTrue(exam.waitForExistence(timeout: 15))
        for _ in 0..<4 where !exam.isHittable { app.swipeUp() }
        exam.tap()
        XCTAssertTrue(app.staticTexts["1 / 3잔"].waitForExistence(timeout: 5))

        let leave = app.navigationBars.buttons["나가기"]
        XCTAssertTrue(leave.waitForExistence(timeout: 3), "모의고사 첫 잔에 나가기 단추가 없음")
        leave.tap()
        XCTAssertTrue(exam.waitForExistence(timeout: 5), "나가기를 눌러도 홈으로 돌아오지 않음")
    }
}
