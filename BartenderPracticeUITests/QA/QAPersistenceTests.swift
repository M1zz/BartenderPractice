import XCTest

/// 강제로 끄고 다시 켜도 기록이 남는가. (한국어 고정)
final class QAPersistenceTests: QABase {

    func test01_PracticeRecordSurvivesForceQuit() {
        launch(); goHomeKo(); resetRecords()
        XCTAssertEqual(attemptsCount(), 0)
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: false)     // 27점
        let score = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]+'")).firstMatch.label
        app.terminate()
        launch()
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 8))
        XCTAssertEqual(attemptsCount(), 1, "다시 켰는데 연습 횟수가 1회가 아님")
        XCTAssertTrue(text("\(score)점").exists, "평균 \(score)점이 남지 않음")
        XCTAssertTrue(text("0%").exists, "합격률 0%가 남지 않음")
        app.swipeUp()
        XCTAssertTrue(text("최근 연습").exists, "최근 연습 칸이 없음")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == '맨해튼'")).count >= 1, "최근 연습에 맨해튼이 없음")
    }

    func test02_PassedRecordUpdatesPassRateAfterRelaunch() {
        launch(); goHomeKo(); resetRecords()
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: true)
        app.terminate(); launch()
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 8))
        XCTAssertEqual(attemptsCount(), 1)
        XCTAssertTrue(text("100점").exists, "평균 100점이 남지 않음")
        XCTAssertTrue(text("100%").exists, "합격률 100%가 남지 않음")
    }

    func test03_ResetRecordsStaysResetAfterForceQuit() {
        launch(); goHomeKo()
        tapButton("랜덤 실습"); makeAnything(); tapButton("완료")
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 5))
        XCTAssertGreaterThan(attemptsCount(), 0)
        resetRecords()
        XCTAssertEqual(attemptsCount(), 0, "초기화가 안 됨")
        app.terminate(); launch()
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 8))
        XCTAssertEqual(attemptsCount(), 0, "초기화한 기록이 다시 켜니 돌아옴")
    }
}
