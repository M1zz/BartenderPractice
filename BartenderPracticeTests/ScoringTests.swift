import XCTest
@testable import BartenderPractice

/// 채점 규칙: 잔 · 조주법 · 가니쉬 20점씩, 재료 40점(이름 50% + 용량 50%), 없는 재료 1개당 5점 감점, 60점 합격.
final class ScoringTests: XCTestCase {
    private let manhattan = CocktailData.cocktail(id: "manhattan")!

    private func perfect(_ cocktail: Cocktail) -> Attempt {
        Attempt(glass: cocktail.glass, method: cocktail.method, items: cocktail.items, garnish: cocktail.garnish)
    }

    func testPerfectAttemptScoresFullMarksForEveryCocktail() {
        for cocktail in CocktailData.all {
            let result = Scorer.score(perfect(cocktail), against: cocktail)
            XCTAssertEqual(result.breakdown.total, 100, cocktail.id)
            XCTAssertTrue(result.checks.allSatisfy { $0.status == .correct }, cocktail.id)
        }
    }

    func testEmptyAttemptScoresZeroAndListsEveryIngredientAsMissing() {
        let result = Scorer.score(Attempt(), against: manhattan)
        XCTAssertEqual(result.breakdown, .zero)
        XCTAssertFalse(result.breakdown.isPassed)
        XCTAssertEqual(result.checks.filter { $0.status == .missing }.count, manhattan.items.count)
    }

    func testWrongAmountEarnsHalfOfThatIngredient() {
        var attempt = perfect(manhattan)
        let first = attempt.items[0]
        let other = Amount.allCases.first { $0 != first.amount }!
        attempt.setAmount(other, for: first.ingredient)

        let result = Scorer.score(attempt, against: manhattan)
        let expected = Int(((Double(manhattan.items.count) - 0.5) / Double(manhattan.items.count) * 40).rounded())
        XCTAssertEqual(result.breakdown.ingredients, expected)
        XCTAssertEqual(result.checks.first { $0.ingredient == first.ingredient }?.status, .wrongAmount)
    }

    func testExtraIngredientCostsFivePoints() {
        var attempt = perfect(manhattan)
        let extra = Ingredient.allCases.first { !attempt.contains($0) }!
        attempt.toggle(extra)

        let result = Scorer.score(attempt, against: manhattan)
        XCTAssertEqual(result.breakdown.ingredients, 35)
        XCTAssertEqual(result.checks.last?.status, .extra)
    }

    func testPassLineIsSixty() {
        XCTAssertTrue(ScoreBreakdown(glass: 20, method: 20, ingredients: 0, garnish: 20).isPassed)
        XCTAssertFalse(ScoreBreakdown(glass: 20, method: 20, ingredients: 19, garnish: 0).isPassed)
    }

    func testExamRecipesAreFortyWithUniqueIDs() {
        XCTAssertEqual(CocktailData.all.count, 40)
        XCTAssertEqual(Set(CocktailData.all.map(\.id)).count, 40)
        XCTAssertTrue(CocktailData.all.allSatisfy { !$0.items.isEmpty })
        XCTAssertEqual(Set(CocktailData.randomSet().map(\.id)).count, 3)
    }
}
