import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation

// MARK: - 칵테일 (Siri · Spotlight · 단축어)
//
// 시험 40종을 Siri 가 이름(한글 · 영어)으로 알아듣는다. Spotlight 에서 "네그로니" 를 치면 레시피가 열린다.
//  • "조주기능사에서 맨해튼 레시피 알려줘" — 앱을 열지 않고 잔 · 기법 · 재료 · 가니쉬를 말하고 글로 돌려준다
//  • "조주기능사에서 맨해튼 실습" — 그 칵테일 실습을 바로 연다
//  • "조주기능사 내 연습 어때" — 연습 횟수 · 평균 · 합격률과 가장 약한 칵테일을 말하고, 약한 칵테일을 돌려준다

struct CocktailEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "칵테일")
    static let defaultQuery = CocktailQuery()

    let id: String
    let name: String
    let englishName: String

    var displayRepresentation: DisplayRepresentation {
        // 한국어는 한글 이름 + 영어 이름, 그 밖의 언어는 영어 이름만.
        guard let cocktail, let original = cocktail.originalName else {
            return DisplayRepresentation(title: "\(englishName)")
        }
        return DisplayRepresentation(title: "\(cocktail.displayName)", subtitle: "\(original)")
    }

    init(_ cocktail: Cocktail) {
        id = cocktail.id
        name = cocktail.name
        englishName = cocktail.englishName
    }

    var cocktail: Cocktail? { CocktailData.cocktail(id: id) }

    /// Spotlight 에 40종을 싣는다(iOS 18+). 레시피는 앱에 들어 있는 공개 자료라 앱을 열 때마다 같은 것을 다시 싣는다.
    static func reindex() async {
        guard #available(iOS 18.0, *) else { return }
        let index = CSSearchableIndex.default()
        try? await index.indexAppEntities(CocktailData.all.map(CocktailEntity.init))
    }
}

@available(iOS 18.0, *)
extension CocktailEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
        let set = defaultAttributeSet
        set.alternateNames = [name, englishName]
        set.textContent = cocktail?.recipeText
        return set
    }
}

/// 단축어에서 글을 받는 동작으로 넘기면 레시피 전체가 간다.
extension CocktailEntity: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { $0.cocktail?.recipeText ?? $0.englishName }
    }
}

struct CocktailQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [CocktailEntity] {
        identifiers.compactMap(CocktailData.cocktail(id:)).map(CocktailEntity.init)
    }

    /// 한글 · 영어 이름에서 찾는다(띄어쓰기 무시).
    func entities(matching string: String) async throws -> [CocktailEntity] {
        CocktailData.matching(string).map(CocktailEntity.init)
    }

    func suggestedEntities() async throws -> [CocktailEntity] {
        CocktailData.all.map(CocktailEntity.init)
    }
}

extension CocktailData {
    static func matching(_ text: String) -> [Cocktail] {
        func squeeze(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "").lowercased() }
        let query = squeeze(text)
        guard !query.isEmpty else { return [] }
        return all.filter { squeeze($0.name).contains(query) || squeeze($0.englishName).contains(query) }
    }
}

extension Cocktail {
    /// "맨해튼 (Manhattan)" · 잔 · 기법 · 재료 한 줄씩 · 가니쉬 · 팁. 메모 · 미리 알림에 그대로 붙는다.
    /// 잔 · 기법 · 재료는 시험 용어(영어)로 적는다. 한국어가 아닌 화면은 영어 이름만.
    var recipeText: String {
        let title = originalName.map { "\(name) (\($0))" } ?? englishName
        var lines = [title, "\(glass.rawValue) · \(method.rawValue)"]
        lines += items.map { item in
            [item.ingredient.termName, item.amount.rawValue, item.note].compactMap { $0 }.joined(separator: " ")
        }
        lines.append(garnish == .none ? garnish.displayName : String(localized: "가니쉬: \(garnish.displayName)"))
        if let tip = localizedTip { lines.append(String(localized: "팁: \(tip)")) }
        return lines.joined(separator: "\n")
    }

    /// Siri 가 읽는 한 문장 — "맨해튼: Cocktail Glass · Stir. Bourbon Whiskey 1 1/2 oz, … 가니쉬 Cherry (체리)."
    var spokenRecipe: String {
        let parts = items.map { "\($0.ingredient.termName) \($0.amount.rawValue)" }.joined(separator: ", ")
        if garnish == .none {
            return "\(displayName): \(glass.rawValue) · \(method.rawValue). \(parts). \(garnish.displayName)."
        }
        return String(localized: "\(displayName): \(glass.rawValue) · \(method.rawValue). \(parts). 가니쉬 \(garnish.displayName).")
    }
}

extension Ingredient {
    /// 레시피 글에 적는 시험 용어. 한국어는 원래 적던 그대로, 그 밖은 한글 없는 영어 이름.
    var termName: String { AppLanguage.isKorean ? rawValue : displayName }
}

// MARK: - 인텐트

struct CocktailRecipeIntent: AppIntent {
    static let title: LocalizedStringResource = "칵테일 레시피"
    static let description = IntentDescription("시험 칵테일의 잔 · 기법 · 재료 · 가니쉬를 알려 줍니다. 앱을 열지 않아도 돼요.")

    @Parameter(title: "칵테일", requestValueDialog: "어떤 칵테일이요?")
    var cocktail: CocktailEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$cocktail) 레시피")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let recipe = cocktail.cocktail else { throw CocktailIntentError.notFound }
        return .result(value: recipe.recipeText, dialog: "\(recipe.spokenRecipe)")
    }
}

struct PracticeCocktailIntent: AppIntent {
    static let title: LocalizedStringResource = "칵테일 실습"
    static let description = IntentDescription("고른 칵테일 실습을 바로 엽니다.")
    static let openAppWhenRun = true

    @Parameter(title: "칵테일", requestValueDialog: "어떤 칵테일을 실습할까요?")
    var cocktail: CocktailEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$cocktail) 실습")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let recipe = cocktail.cocktail else { throw CocktailIntentError.notFound }
        ShortcutInbox.shared.pending = .practice(recipe)
        return .result()
    }
}

/// Spotlight · Siri 에서 칵테일을 누르면 레시피가 열린다.
struct OpenCocktailIntent: OpenIntent {
    static let title: LocalizedStringResource = "칵테일 레시피 열기"

    @Parameter(title: "칵테일")
    var target: CocktailEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let recipe = target.cocktail else { throw CocktailIntentError.notFound }
        ShortcutInbox.shared.pending = .recipe(recipe)
        return .result()
    }
}

struct PracticeStatsIntent: AppIntent {
    static let title: LocalizedStringResource = "내 연습 기록"
    static let description = IntentDescription("연습 횟수 · 평균 점수 · 합격률과 가장 약한 칵테일을 알려 주고, 약한 칵테일을 돌려줍니다.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[CocktailEntity]> & ProvidesDialog {
        let history = HistoryStore.shared
        guard let average = history.averageScore, let rate = history.passRate else {
            return .result(value: [], dialog: "아직 연습 기록이 없어요. 랜덤 실습부터 해 보세요.")
        }
        let weakest = history.weakest(limit: 3)
        let count = history.records.count
        if let worst = weakest.first, worst.average < ScoreBreakdown.passLine {
            return .result(value: weakest.map { CocktailEntity($0.cocktail) },
                           dialog: "\(count)번 연습했고 평균 \(average)점, 합격률 \(rate)%예요. 가장 약한 건 \(worst.cocktail.displayName)(\(worst.average)점)이에요.")
        }
        return .result(value: weakest.map { CocktailEntity($0.cocktail) },
                       dialog: "\(count)번 연습했고 평균 \(average)점, 합격률 \(rate)%예요.")
    }
}

enum CocktailIntentError: Error, CustomLocalizedStringResourceConvertible {
    case notFound
    var localizedStringResource: LocalizedStringResource { "그 칵테일을 찾지 못했어요." }
}
