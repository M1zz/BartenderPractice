import XCTest

/// 스토어 설명이 약속한 일을 첫 화면부터 결과까지 따라간다. (한국어 고정)
final class QACoreTests: QABase {

    /// 처음 켜면 한 잔을 채점해 보며 시작한다(설치 직후에만 의미 있음).
    func test00_FirstLaunchOnboardingScoresOneDrink() throws {
        launch()
        guard app.buttons["건너뛰기"].waitForExistence(timeout: 5),
              textContaining("주문이 들어왔어요").exists else {
            throw XCTSkip("온보딩이 안 보임 — 새로 설치한 상태가 아님")
        }
        tapButton("칵테일 글라스 (마티니)")
        tapButton("스터 (휘젓기)")
        app.swipeUp()   // 마지막 가니쉬 칸은 아래 '채점하기' 띠에 가려 있어 사람도 쓸어 올려 고른다
        tapButton("Green Olive (그린 올리브)")
        let grade = app.buttons.matching(NSPredicate(format: "label == '채점하기' AND enabled == true")).firstMatch
        if grade.waitForExistence(timeout: 2) { grade.tap() }
        XCTAssertTrue(text("100점").waitForExistence(timeout: 5), "온보딩 정답인데 100점이 아님")
        tapButton("다음")
        tapButton("나중에")
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 5))
        // 다시 켜면 온보딩이 다시 나오지 않는다
        app.terminate(); launch()
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 8), "다시 켰는데 홈이 아님")
        XCTAssertFalse(textContaining("주문이 들어왔어요").exists, "온보딩이 또 나옴")
    }

    /// 칵테일 골라서 실습: 레시피대로 고르면 100점 합격.
    func test01_PickedCocktailPerfectScoreIs100() {
        launch(); goHomeKo()
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: true)
        XCTAssertTrue(text("100").waitForExistence(timeout: 3), "정답대로 골랐는데 100점이 아님")
        XCTAssertTrue(text("합격").exists, "합격 표시가 없음")
        app.swipeUp()
        XCTAssertFalse(textContaining("빠짐").exists, "넣은 재료가 빠짐으로 나옴")
    }

    /// 틀리면 어디서 틀렸는지 정답과 나란히 보여 주고, 점수 배분이 설명과 맞다.
    func test02_WrongChoicesShowCorrectAnswerSideBySide() {
        launch(); goHomeKo()
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: false)
        XCTAssertTrue(text("불합격").exists, "잔·조주법·재료를 틀렸는데 불합격이 아님")
        XCTAssertTrue(text("정답: 칵테일 글라스 (마티니)").exists, "잔 정답이 안 보임")
        XCTAssertTrue(text("정답: 스터 (휘젓기)").exists, "조주법 정답이 안 보임")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == '0 / 20점'")).count, 2, "틀린 잔·조주법이 각 0/20점이 아님")
        XCTAssertTrue(text("20 / 20점").exists, "맞힌 가니쉬가 20/20점이 아님")
        app.swipeUp()
        XCTAssertTrue(text("빠짐 (정답 3/4 oz)").exists, "빠진 재료가 표시되지 않음")
        XCTAssertTrue(text("빠짐 (정답 1 dash)").exists)
    }

    /// 레시피에 없는 재료를 넣으면 감점된다.
    func test03_ExtraIngredientCostsPoints() {
        launch(); goHomeKo()
        startPicked("맨해튼", "맨해튼")
        tapButton("칵테일 글라스 (마티니)"); next()
        addIngredient("버번", "버번 위스키", "1 1/2 oz")
        addIngredient("스위트", "스위트 베르무트", "3/4 oz")
        addIngredient("앙고스투라", "앙고스투라 비터스", "1 dash")
        addIngredient("보드카", "보드카", "1 oz")
        next(); tapButton("스터 (휘젓기)"); next()
        tapButton("Cherry (체리)"); tapButton("채점하기")
        XCTAssertTrue(text("채점 결과").waitForExistence(timeout: 8))
        XCTAssertTrue(text("95").exists, "없는 재료 하나 넣었는데 95점이 아님(설명: 1개당 5점 감점)")
    }

    /// 랜덤 실습: 40종 중 한 잔을 주문받아 끝까지 채점받는다.
    func test04_RandomPracticeOrdersAndScores() {
        launch(); goHomeKo()
        tapButton("랜덤 실습")
        XCTAssertTrue(text("주문").waitForExistence(timeout: 5), "주문이 안 보임")
        makeAnything()
        XCTAssertTrue(text("채점 결과").waitForExistence(timeout: 8), "랜덤 실습 결과가 안 뜸")
        XCTAssertTrue(text("/ 100").exists)
        tapButton("완료")
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 5), "완료 후 홈으로 안 돌아옴")
    }

    /// 모의고사: 3잔, 7분 타이머가 줄어든다.
    func test05_MockExamThreeDrinksSevenMinutes() {
        launch(); goHomeKo()
        tapButton("모의고사")
        XCTAssertTrue(text("1 / 3잔").waitForExistence(timeout: 5), "1/3잔 표시 없음")
        let timer = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]:[0-9][0-9]'")).firstMatch
        XCTAssertTrue(timer.exists, "타이머 없음")
        XCTAssertTrue(timer.label.hasPrefix("6:") || timer.label == "7:00", "7분에서 시작하지 않음: \(timer.label)")
        let t1 = timer.label; sleep(3)
        XCTAssertNotEqual(t1, timer.label, "타이머가 멈춰 있음")
        makeAnything()
        XCTAssertTrue(text("2 / 3잔").waitForExistence(timeout: 6), "첫 잔 뒤 2/3잔으로 안 넘어감")
        makeAnything()
        XCTAssertTrue(text("3 / 3잔").waitForExistence(timeout: 6))
        makeAnything()
        // 3잔을 다 내면 결과(점수)가 나온다
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '점' OR label CONTAINS '합격'")).firstMatch.waitForExistence(timeout: 8),
                      "3잔을 다 냈는데 결과가 안 보임")
        shot("exam-result")
    }

    /// 모의고사 도중에 그만두고 홈으로 돌아갈 수 있다(막다른 화면 아님).
    func test06_MockExamCanBeLeftMidway() {
        launch(); goHomeKo()
        tapButton("모의고사")
        XCTAssertTrue(text("1 / 3잔").waitForExistence(timeout: 5))
        shot("exam-no-exit")
        let exit = app.buttons.matching(NSPredicate(format: "label IN {'나가기','닫기','그만두기','종료','취소','뒤로'} OR identifier == 'BackButton' OR identifier == 'xmark'")).firstMatch
        if exit.exists && exit.isHittable {
            exit.tap()
            let confirm = app.buttons.matching(NSPredicate(format: "label IN {'나가기','그만두기','종료','확인'}")).firstMatch
            if confirm.waitForExistence(timeout: 2) { confirm.tap() }
        } else {
            app.swipeDown(velocity: .fast)
        }
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 4),
                      "모의고사 첫 잔에서 홈으로 돌아갈 버튼이 없고, 아래로 쓸어도 닫히지 않음")
    }

    /// 표준 레시피 40가지를 베이스별로 찾아본다.
    func test07_RecipeBookHas40AndFiltersByBase() {
        launch(); goHomeKo()
        tapButton("칵테일 골라서")
        XCTAssertTrue(text("40종").waitForExistence(timeout: 5), "40종이 아님")
        tapButton("진")
        let count = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]+종'")).firstMatch
        XCTAssertTrue(count.waitForExistence(timeout: 3))
        XCTAssertNotEqual(count.label, "40종", "진으로 걸렀는데 40종 그대로")
        let rows = app.cells.buttons.matching(NSPredicate(format: "label CONTAINS ' · '")).allElementsBoundByIndex
        XCTAssertFalse(rows.isEmpty)
        for r in rows where r.isHittable { XCTAssertTrue(r.label.contains("· 진 ·"), "진 목록에 다른 베이스: \(r.label)") }
        // 다른 베이스도 비어 있지 않다
        for base in ["위스키", "브랜디", "보드카", "럼", "데킬라", "리큐르", "와인", "전통주", "무알코올"] {
            let chip = app.buttons[base].firstMatch
            if !chip.isHittable { app.cells.firstMatch.swipeLeft() }
            chip.tap()
            XCTAssertNotEqual(count.label, "0종", "\(base) 목록이 비었음")
        }
    }

    /// 평균이 낮은 칵테일을 골라 다시 연습하게 해 준다.
    func test08_WeakCocktailListedAndPracticeable() {
        launch(); goHomeKo(); resetRecords()
        XCTAssertEqual(attemptsCount(), 0, "기록 초기화 뒤 연습 횟수가 0이 아님")
        startPicked("맨해튼", "맨해튼")
        makeManhattan(perfect: false)
        tapButton("완료")
        backToHome()
        XCTAssertTrue(text("보강이 필요한 칵테일").waitForExistence(timeout: 5), "보강이 필요한 칵테일 칸이 없음")
        let weak = button("맨해튼, ")
        XCTAssertTrue(weak.waitForExistence(timeout: 3), "낮은 점수의 맨해튼이 보강 목록에 없음")
        scrollUntilHittable(weak); weak.tap()
        let practice = button("이 칵테일로 실습하기")
        if practice.waitForExistence(timeout: 3) { scrollUntilHittable(practice); practice.tap() }
        XCTAssertTrue(textContaining("잔 고르기").waitForExistence(timeout: 5), "보강 목록에서 연습으로 못 감")
        XCTAssertTrue(text("맨해튼").exists, "다른 칵테일 주문이 나옴")
    }
}
