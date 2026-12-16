import XCTest

/// QA 시험이 같이 쓰는 손놀림. 앱 소스를 보지 않고 화면에서 찾은 이름만 쓴다.
class QABase: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func launch(_ lang: String = "ko", _ locale: String = "ko_KR") {
        app.launchArguments = ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
    }

    /// 온보딩이 떠 있으면 건너뛰어 홈으로 간다(한국어).
    func goHomeKo() {
        if app.buttons["건너뛰기"].waitForExistence(timeout: 3) { app.buttons["건너뛰기"].tap() }
        if app.buttons["나중에"].waitForExistence(timeout: 2) { app.buttons["나중에"].tap() }
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 8), "홈 화면이 뜨지 않음")
    }

    func button(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func tapButton(_ prefix: String, _ file: StaticString = #filePath, _ line: UInt = #line) {
        let b = button(prefix)
        var n = 0
        while !b.waitForExistence(timeout: n == 0 ? 4 : 1) && n < 5 { app.swipeUp(); n += 1 }
        XCTAssertTrue(b.exists, "버튼 없음: \(prefix)", file: file, line: line)
        scrollUntilHittable(b)
        b.tap()
    }

    func scrollUntilHittable(_ e: XCUIElement) {
        var n = 0
        while !e.isHittable && n < 6 { app.swipeUp(); n += 1 }
    }

    func text(_ s: String) -> XCUIElement { app.staticTexts[s].firstMatch }
    func textContaining(_ s: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch
    }

    /// 홈 ▸ 칵테일 골라서 실습 ▸ (검색) ▸ 레시피 ▸ 이 칵테일로 실습하기
    func startPicked(_ search: String, _ rowPrefix: String) {
        tapButton("칵테일 골라서")
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText(search)
        tapButton(rowPrefix)
        tapButton("이 칵테일로 실습하기")
        XCTAssertTrue(textContaining("잔 고르기").waitForExistence(timeout: 5))
    }

    /// 재료를 검색해 넣고 용량을 고른다.
    func addIngredient(_ search: String, _ name: String, _ amount: String) {
        let field = app.textFields["재료 검색"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText(search)
        dismissKeyboard()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
        var tries = 0
        while !row.waitForExistence(timeout: 2) && tries < 3 {
            dismissKeyboard()
            if !row.exists { app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '선택한 재료'")).firstMatch.swipeUp() }
            tries += 1
        }
        XCTAssertTrue(row.exists, "재료 행 없음: \(name)")
        row.tap()
        let clear = app.buttons["검색어 지우기"]
        if clear.exists { clear.tap() }
        dismissKeyboard()
        let cell = app.cells.containing(NSPredicate(format: "label == %@", name))
            .containing(NSPredicate(format: "label BEGINSWITH '용량'")).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 5), "선택한 재료 칸 없음: \(name)")
        cell.buttons.matching(NSPredicate(format: "label BEGINSWITH '용량'")).firstMatch.tap()
        let opt = app.buttons[amount].firstMatch
        XCTAssertTrue(opt.waitForExistence(timeout: 5), "용량 없음: \(amount)")
        opt.tap()
        XCTAssertTrue(cell.buttons["용량, \(amount)"].waitForExistence(timeout: 3), "용량이 바뀌지 않음: \(name) \(amount)")
    }

    func dismissKeyboard() {
        let ret = app.buttons.matching(identifier: "Return").firstMatch
        if ret.exists && ret.frame.maxY <= app.frame.maxY + 1 && ret.frame.minY > 0 {
            ret.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(1)
        }
    }

    /// 뒤로 버튼을 눌러 홈까지 간다.
    func backToHome() {
        var n = 0
        while !app.buttons["설정"].exists && n < 4 {
            let back = app.buttons.matching(identifier: "BackButton").firstMatch
            if app.searchFields.firstMatch.exists, app.buttons["닫기"].exists, !back.exists { app.buttons["닫기"].firstMatch.tap(); sleep(1) }
            if back.exists { back.tap() } else if app.buttons["닫기"].exists { app.buttons["닫기"].firstMatch.tap() } else { break }
            n += 1; sleep(1)
        }
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 4), "뒤로를 눌러도 홈에 못 감")
    }

    /// 홈의 '기록 초기화' 로 기록을 비운다(앞 시험이 남긴 기록에 기대지 않으려고).
    func resetRecords() {
        let reset = button("기록 초기화")
        var n = 0
        while !reset.exists && n < 4 { app.swipeUp(); n += 1 }
        guard reset.exists else { return }   // 기록이 없으면 버튼도 없다
        scrollUntilHittable(reset); reset.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "(label CONTAINS '초기화' OR label CONTAINS '삭제') AND NOT (label == '기록 초기화' AND identifier == '')")).allElementsBoundByIndex.last
        let anyConfirm = app.alerts.buttons.matching(NSPredicate(format: "label CONTAINS '초기화' OR label CONTAINS '삭제'")).firstMatch
        if anyConfirm.waitForExistence(timeout: 3) { anyConfirm.tap() }
        else if app.sheets.buttons.firstMatch.exists { app.sheets.buttons.matching(NSPredicate(format: "label CONTAINS '초기화' OR label CONTAINS '삭제'")).firstMatch.tap() }
        else { confirm?.tap() }
        app.swipeDown(); app.swipeDown()
    }

    func next() { tapButton("다음") }

    /// 맨해튼을 고른 대로 만든다. perfect=false 면 잔·조주법을 틀린다.
    func makeManhattan(perfect: Bool) {
        tapButton(perfect ? "칵테일 글라스 (마티니)" : "올드 패션드 글라스")
        next()
        addIngredient("버번", "버번 위스키", "1 1/2 oz")
        if perfect {
            addIngredient("스위트", "스위트 베르무트", "3/4 oz")
            addIngredient("앙고스투라", "앙고스투라 비터스", "1 dash")
        }
        next()
        tapButton(perfect ? "스터 (휘젓기)" : "빌드 (직접 넣기)")
        next()
        tapButton("Cherry (체리)")
        tapButton("채점하기")
        XCTAssertTrue(text("채점 결과").waitForExistence(timeout: 8), "채점 결과 화면이 안 뜸")
    }

    /// 아무거나 첫 칸을 골라 한 잔을 끝낸다(랜덤·모의고사용).
    func makeAnything(finishLabel: String = "채점하기") {
        XCTAssertTrue(textContaining("잔 고르기").waitForExistence(timeout: 5))
        tapButton("칵테일 글라스 (마티니)")
        next()
        XCTAssertTrue(textContaining("술·재료 고르기").waitForExistence(timeout: 5))
        app.cells.buttons.matching(NSPredicate(format: "label CONTAINS ','")).firstMatch.tap()
        next()
        XCTAssertTrue(textContaining("조주법 고르기").waitForExistence(timeout: 5))
        tapButton("스터")
        next()
        XCTAssertTrue(textContaining("가니쉬 고르기").waitForExistence(timeout: 5))
        tapButton("가니쉬 없음")
        let finish = app.buttons.matching(NSPredicate(format: "label == %@ AND enabled == true", finishLabel)).firstMatch
        if finish.waitForExistence(timeout: 3) { finish.tap() } else {
            // 모의고사는 마지막 버튼 이름이 다를 수 있다 — 켜진 오른쪽 아래 버튼을 누른다.
            let any = app.buttons.matching(NSPredicate(format: "enabled == true AND (label CONTAINS '다음' OR label CONTAINS '채점' OR label CONTAINS '제출' OR label CONTAINS '완료')")).allElementsBoundByIndex.last
            XCTAssertNotNil(any, "한 잔을 끝낼 버튼이 없음"); any?.tap()
        }
    }

    /// 홈의 '연습 횟수' 숫자.
    func attemptsCount() -> Int {
        let label = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '회'")).firstMatch
        guard label.waitForExistence(timeout: 5) else {
            return text("나의 기록").exists ? -1 : 0   // 기록이 없으면 '나의 기록' 칸이 통째로 숨는다
        }
        return Int(label.label.replacingOccurrences(of: "회", with: "")) ?? -1
    }

    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }

    override func tearDown() {
        if let run = testRun, run.failureCount > 0, app != nil {
            shot("FAIL-\(name)")
            print("=====HIERARCHY \(name)=====\n\(app.debugDescription)\n=====END=====")
        }
        super.tearDown()
    }
}
