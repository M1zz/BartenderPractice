import XCTest

/// 주요 화면의 버튼을 하나씩 눌러 반응 없음 · 죽음 · 막다른 화면을 찾는다. (한국어 고정)
final class QAButtonTests: QABase {

    func test01_PracticeHintPrevExit() {
        launch(); goHomeKo()
        startPicked("맨해튼", "맨해튼")
        // 힌트: 레시피가 열리고 닫힌다
        app.buttons["레시피 힌트"].tap()
        XCTAssertTrue(text("Sweet Vermouth").waitForExistence(timeout: 4), "힌트에 레시피가 안 보임")
        app.buttons["닫기"].firstMatch.tap()
        XCTAssertTrue(textContaining("잔 고르기").waitForExistence(timeout: 4), "힌트를 닫았는데 실습으로 안 돌아옴")
        // 이전: 한 단계 뒤로, 고른 잔은 그대로
        tapButton("칵테일 글라스 (마티니)"); next()
        XCTAssertTrue(textContaining("술·재료 고르기").waitForExistence(timeout: 4))
        app.buttons.matching(NSPredicate(format: "label == '이전'")).allElementsBoundByIndex.last!.tap()
        XCTAssertTrue(textContaining("잔 고르기").waitForExistence(timeout: 4), "이전이 안 됨")
        // 잔 격자는 '선택됨' 을 접근성으로 알리지 않아, 고른 잔이 남았는지는 '다음' 이 켜져 있는지로 본다
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == '다음'")).allElementsBoundByIndex.last!.isEnabled, "이전으로 오니 고른 잔이 풀림")
        // 나가기: 실습을 떠난다
        app.buttons["나가기"].tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label IN {'나가기','그만두기','확인'}")).allElementsBoundByIndex.last
        if app.alerts.count > 0 || app.sheets.count > 0 { confirm?.tap() }
        XCTAssertFalse(textContaining("잔 고르기").waitForExistence(timeout: 2) && textContaining("잔 고르기").isHittable, "나가기가 안 됨")
    }

    func test02_ResultRetrySameCocktail() {
        launch(); goHomeKo()
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: false)
        tapButton("같은 칵테일 다시 하기")
        XCTAssertTrue(textContaining("1/4").waitForExistence(timeout: 5), "다시 하기가 1단계로 안 감")
        XCTAssertTrue(text("맨해튼").exists, "다시 하기가 다른 칵테일을 줌")
        XCTAssertFalse(app.buttons["칵테일 글라스 (마티니)"].isSelected || app.buttons["올드 패션드 글라스"].isSelected, "다시 하기인데 앞 선택이 남아 있음")
    }

    func test03_HomeRecipeBookLink() {
        launch(); goHomeKo()
        tapButton("표준 레시피 40종 보기")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '40'")).firstMatch.waitForExistence(timeout: 4), "레시피 40종 화면이 안 뜸")
        backToHome()
    }

    func test04_SettingsRowsOpenAndReturn() {
        launch(); goHomeKo()
        app.buttons["설정"].tap()
        XCTAssertTrue(text("설정").waitForExistence(timeout: 4))
        for row in ["앞으로 만들 기능", "Siri와 단축어", "백업 및 복원"] {
            tapButton(row)
            sleep(1)
            XCTAssertFalse(app.buttons[row].isHittable && text("설정").isHittable, "\(row) 를 눌렀는데 아무 일도 없음")
            shot("settings-\(row)")
            let back = app.buttons.matching(identifier: "BackButton").firstMatch
            if back.exists { back.tap() } else {
                let close = app.buttons.matching(NSPredicate(format: "label IN {'닫기','완료','취소'}")).firstMatch
                XCTAssertTrue(close.exists, "\(row) 화면에서 돌아갈 길이 없음"); close.tap()
            }
            XCTAssertTrue(app.buttons[row].waitForExistence(timeout: 4), "\(row) 에서 설정으로 못 돌아옴")
        }
        // 바깥으로 나가는 것은 누르지 않고 있는지만 본다
        for row in ["피드백 보내기", "리뷰 남기기"] { XCTAssertTrue(app.buttons[row].isEnabled, "\(row) 가 꺼져 있음") }
        for link in ["개인정보 처리방침", "지원 페이지"] { XCTAssertTrue(app.links[link].exists, "\(link) 링크 없음") }
        let version = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]{4}\\\\.[0-9]+\\\\.[0-9]+ \\\\([0-9]+\\\\)'")).firstMatch
        XCTAssertTrue(version.exists, "버전 표시 없음")
        backToHome()
    }

    func test05_SiriTipCloses() throws {
        launch(); goHomeKo()
        tapButton("칵테일 골라서")
        guard text("Siri에게 이렇게 말해 보세요").waitForExistence(timeout: 4) else { throw XCTSkip("Siri 안내가 이번엔 안 뜸(이미 닫힘)") }
        app.buttons.matching(identifier: "xmark").firstMatch.tap()
        XCTAssertFalse(text("Siri에게 이렇게 말해 보세요").waitForExistence(timeout: 2), "Siri 안내가 닫히지 않음")
    }
}
