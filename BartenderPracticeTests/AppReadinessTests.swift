import XCTest
import LeeoKit
@testable import BartenderPractice

final class AppReadinessTests: XCTestCase {
    /// LeeoKit 계약(피드백 · 정책 링크 · 로드맵 등)이 출시해도 되는 상태인지.
    func testSpecIsReleasable() {
        let issues = LeeoPreflight.audit(BartenderSpec.self)
        XCTAssertTrue(issues.isReleasable, issues.map(\.message).joined(separator: "\n"))
    }

    /// 영어 화면에 한글이 새지 않는다 — 잔 · 조주법 · 가니쉬 · 재료 · 베이스 · 칵테일 팁 이름 전부.
    func testEnglishNamesHaveNoHangul() throws {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let en = try XCTUnwrap(Bundle(path: path))
        let keys = Glass.allCases.map(\.koreanName)
            + Method.allCases.flatMap { [$0.koreanName, $0.detail] }
            + Garnish.allCases.map(\.rawValue)
            + Ingredient.allCases.map(\.koreanName)
            + IngredientCategory.allCases.map(\.rawValue)
            + Base.allCases.map(\.rawValue)
            + CocktailData.all.compactMap(\.tip)
        for key in keys {
            let english = en.localizedString(forKey: key, value: nil, table: nil)
            XCTAssertNil(english.range(of: "\\p{Hangul}", options: .regularExpression), "\(key) → \(english)")
        }
        XCTAssertTrue(CocktailData.all.allSatisfy { $0.englishName.range(of: "\\p{Hangul}", options: .regularExpression) == nil })
    }
}

/// 연습 기록을 읽지 못해도 원본은 남는다 — 다음 저장이 빈 기록으로 덮어써도.
@MainActor
final class HistoryStoreTests: XCTestCase {
    private let key = "practice.history.v1"
    private var saved: (Data?, Data?)

    override func setUp() async throws {
        saved = (UserDefaults.standard.data(forKey: key), UserDefaults.standard.data(forKey: key + ".unreadable"))
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(saved.0, forKey: key)
        UserDefaults.standard.set(saved.1, forKey: key + ".unreadable")
    }

    func testUnreadableHistoryIsPreservedBeforeNextSave() throws {
        let broken = Data("not json".utf8)
        UserDefaults.standard.set(broken, forKey: key)
        UserDefaults.standard.removeObject(forKey: key + ".unreadable")

        let store = HistoryStore()
        XCTAssertTrue(store.records.isEmpty)
        store.add(cocktail: CocktailData.all[0], score: .zero, mode: .practice)

        XCTAssertEqual(UserDefaults.standard.data(forKey: key + ".unreadable"), broken)
        XCTAssertEqual(HistoryStore().records.count, 1)
    }

    func testRecordsSurviveRelaunch() {
        UserDefaults.standard.removeObject(forKey: key)
        let store = HistoryStore()
        store.add(cocktail: CocktailData.all[1], score: ScoreBreakdown(glass: 20, method: 20, ingredients: 40, garnish: 20),
                  mode: .exam)
        let reloaded = HistoryStore()
        XCTAssertEqual(reloaded.records.first?.cocktailID, CocktailData.all[1].id)
        XCTAssertEqual(reloaded.averageScore, 100)
        XCTAssertEqual(reloaded.passRate, 100)
    }
}
