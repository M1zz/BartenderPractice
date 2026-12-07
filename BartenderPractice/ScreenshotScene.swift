#if DEBUG
import Foundation

/// 스토어 스크린샷용 — `-ScreenshotScene home|practice|result|exam|recipe` 로 실행하면 그 화면을 연다. DEBUG 전용.
/// 새 디자인(`-leeo.preview.design.new YES`)에서는 `cell`(40칸의 한 칸을 누른 모습) · `ingredients`(재료 단계)도 있다.
enum ScreenshotScene {
    static var current: String? { UserDefaults.standard.string(forKey: "ScreenshotScene") }

    @MainActor
    static func prepare(history: HistoryStore) -> [Route]? {
        guard let scene = current else { return nil }
        seed(history)
        let pick = { (id: String) in CocktailData.cocktail(id: id)! }
        if NewDesign.isOn {
            switch scene {
            case "ingredients", "result": return [.practice(pick("margarita"))]
            case "cell": return []
            default: break
            }
        }
        switch scene {
        case "practice": return [.practice(pick("margarita"))]
        case "exam": return [.mockExam]
        case "recipe": return [.recipeList, .recipe(pick("singapore-sling"))]
        case "result":
            let c = pick("manhattan")
            var a = Attempt(glass: c.glass, method: c.method, items: c.items, garnish: c.garnish)
            a.items[1] = RecipeItem(ingredient: c.items[1].ingredient, amount: .oneOz)
            return [.examResult(cocktail: c, attempt: a, result: Scorer.score(a, against: c))]
        default: return []
        }
    }

    @MainActor
    private static func seed(_ history: HistoryStore) {
        history.clear()
        if NewDesign.isOn { return seedBoard(history) }
        let plan: [(String, Int)] = [("negroni", 100), ("margarita", 90), ("sidecar", 85), ("pousse-cafe", 45),
                                     ("singapore-sling", 55), ("manhattan", 95), ("mai-tai", 50), ("jindo", 80),
                                     ("dry-martini", 100), ("kir", 100), ("pousse-cafe", 60), ("mai-tai", 65)]
        for (id, total) in plan.reversed() {
            guard let c = CocktailData.cocktail(id: id) else { continue }
            var a = Attempt(glass: c.glass, method: c.method, items: c.items, garnish: c.garnish)
            if total < 100 { a.garnish = nil }
            if total < 80 { a.method = nil }
            if total < 60 { a.glass = nil }
            history.add(cocktail: c, score: Scorer.score(a, against: c).breakdown, mode: total == 85 ? .exam : .practice)
        }
    }

    /// 새 홈의 40칸이 세 가지 상태를 고루 보이게: 합격선 24잔, 다시 볼 잔 4잔, 아직 12잔.
    @MainActor
    private static func seedBoard(_ history: HistoryStore) {
        let pattern = Array("ggggggcg" + "gggcgggg" + "ggcggggg" + "gcgg")
        for (cocktail, mark) in zip(CocktailData.all, pattern).reversed() {
            var a = Attempt(glass: cocktail.glass, method: cocktail.method, items: cocktail.items, garnish: cocktail.garnish)
            if mark == "c" { a.glass = nil; a.method = nil; a.garnish = nil }
            let score = Scorer.score(a, against: cocktail).breakdown
            // 합격선은 최근 두 번이 모두 60점 이상이어야 한다.
            history.add(cocktail: cocktail, score: score, mode: .practice)
            if mark == "g" { history.add(cocktail: cocktail, score: score, mode: .practice) }
        }
    }
}
#endif
