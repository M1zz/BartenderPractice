import XCTest

/// 언어마다 주요 화면을 돌며 번역 안 된 글 · 키 노출 · 죽음을 잡는다.
/// 화면 이동은 문구가 아니라 자리 · 종류 · 식별자로 한다.
final class QALocaleTests: QABase {
    var problems: [String] = []

    func scan(_ screen: String, noHangul: Bool) {
        sleep(1)
        shot("\(screen)")
        let all = app.descendants(matching: .any).allElementsBoundByIndex.prefix(400)
        for e in all {
            let l = e.label
            if l.isEmpty { continue }
            if l.range(of: "^[a-z]+([._][a-zA-Z0-9]+)+$", options: .regularExpression) != nil, !l.contains(" ") {
                problems.append("[\(screen)] 키가 그대로 보임: \(l)")
            }
            if noHangul, l.range(of: "[가-힣]", options: .regularExpression) != nil {
                if !(e.elementType == .key || e.elementType == .keyboard) { problems.append("[\(screen)] 한글이 섞임: \(l)") }
            }
        }
    }

    func dismissOnboarding() {
        // 온보딩이면 맨 위 오른쪽 버튼(건너뛰기)과 맨 아래 작은 버튼(나중에)을 누른다
        if !app.buttons.matching(identifier: "gearshape").firstMatch.waitForExistence(timeout: 3) {
            app.navigationBars.buttons.firstMatch.tap()
            sleep(1)
            app.buttons.allElementsBoundByIndex.last?.tap()
        }
        XCTAssertTrue(app.buttons.matching(identifier: "gearshape").firstMatch.waitForExistence(timeout: 6), "홈이 안 뜸")
    }

    /// 아래 오른쪽 '다음' 자리 버튼
    func nextButton() -> XCUIElement {
        let bs = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > 800 && $0.frame.minX > 250 && $0.isEnabled }
        return bs.last ?? app.buttons.element(boundBy: 0)
    }

    func walk(_ lang: String, _ locale: String, noHangul: Bool) {
        launch(lang, locale)
        dismissOnboarding()
        scan("\(lang)-01-home", noHangul: noHangul)
        app.swipeUp(); scan("\(lang)-02-home-bottom", noHangul: noHangul); app.swipeDown(); app.swipeDown()
        // 칵테일 골라서 실습(홈 두 번째 줄)
        app.cells.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5), "레시피 목록이 안 뜸")
        scan("\(lang)-03-recipes", noHangul: noHangul)
        // 첫 칵테일(맨해튼) — 칩 줄 다음의 첫 칵테일 행
        app.cells.buttons.matching(NSPredicate(format: "label CONTAINS ' · '")).firstMatch.tap()
        sleep(1)
        scan("\(lang)-04-recipe-detail", noHangul: noHangul)
        app.swipeUp(); app.swipeUp()
        app.cells.buttons.allElementsBoundByIndex.last!.tap()   // 이 칵테일로 실습하기
        sleep(1)
        scan("\(lang)-05-step-glass", noHangul: noHangul)
        let glasses = app.buttons.allElementsBoundByIndex.filter { $0.frame.width > 100 && $0.frame.width < 140 }
        XCTAssertFalse(glasses.isEmpty, "잔 칸이 없음"); glasses.first!.tap()
        nextButton().tap()
        scan("\(lang)-06-step-ingredients", noHangul: noHangul)
        app.cells.buttons.allElementsBoundByIndex.first { $0.frame.width > 300 && $0.isHittable }!.tap()
        sleep(1)
        let amount = app.cells.buttons.allElementsBoundByIndex.first { $0.frame.minX > 250 && $0.frame.width < 120 }
        amount?.tap(); sleep(1)
        scan("\(lang)-07-amount-menu", noHangul: noHangul)
        app.buttons.matching(NSPredicate(format: "label CONTAINS '1 1/2'")).firstMatch.tap()
        nextButton().tap()
        scan("\(lang)-08-step-method", noHangul: noHangul)
        app.buttons.allElementsBoundByIndex.first { $0.frame.width > 380 }?.tap()
        nextButton().tap()
        scan("\(lang)-09-step-garnish", noHangul: noHangul)
        app.buttons.allElementsBoundByIndex.first { $0.frame.width > 380 }?.tap()
        let grade = app.buttons.allElementsBoundByIndex.filter { $0.frame.minY > 800 && $0.isEnabled && $0.frame.minX > 100 }.last
        grade?.tap(); sleep(2)
        scan("\(lang)-10-result", noHangul: noHangul)
        app.swipeUp(); scan("\(lang)-11-result-bottom", noHangul: noHangul)
        app.terminate(); launch(lang, locale)
        XCTAssertTrue(app.buttons.matching(identifier: "gearshape").firstMatch.waitForExistence(timeout: 6))
        // 모의고사(홈 세 번째 줄)
        app.cells.buttons.element(boundBy: 2).tap(); sleep(1)
        scan("\(lang)-12-exam", noHangul: noHangul)
        app.terminate(); launch(lang, locale)
        XCTAssertTrue(app.buttons.matching(identifier: "gearshape").firstMatch.waitForExistence(timeout: 6))
        app.buttons.matching(identifier: "gearshape").firstMatch.tap(); sleep(1)
        scan("\(lang)-13-settings", noHangul: noHangul)
        app.cells.buttons.firstMatch.tap(); sleep(1)
        scan("\(lang)-14-roadmap", noHangul: noHangul)
        print("=====LOCALE \(lang) PROBLEMS=====\n" + problems.joined(separator: "\n") + "\n=====END=====")
        XCTAssertTrue(problems.isEmpty, "\(lang): " + problems.prefix(8).joined(separator: " | "))
    }

    func test_en_US() { walk("en-US", "en_US", noHangul: true) }
    func test_ko() { walk("ko", "ko_KR", noHangul: false) }
}
