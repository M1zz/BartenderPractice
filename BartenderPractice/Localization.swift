import Foundation

/// 한국어 키를 화면 언어로 옮긴다.
/// 채점 · 기록에 쓰는 값(enum rawValue, 칵테일 id)은 그대로 두고, 보일 때만 옮긴다.
func L(_ key: String) -> String {
    String(localized: String.LocalizationValue(key))
}

enum AppLanguage {
    /// 한국어 화면이면 시험 용어(영어 원어)를 작은 글자로 함께 보인다.
    /// 다른 언어 화면은 이름이 이미 영어라 한 줄만 보인다.
    static let isKorean = Bundle.main.preferredLocalizations.first?.hasPrefix("ko") ?? true
}

// MARK: - 화면에 보이는 이름

extension Base {
    var displayName: String { L(rawValue) }
}

extension Glass {
    var displayName: String { L(koreanName) }
}

extension Method {
    var displayName: String { L(koreanName) }
    var localizedDetail: String { L(detail) }
    /// 한국어 화면에서만 함께 보이는 영어 원어.
    var originalName: String? { AppLanguage.isKorean ? rawValue : nil }
}

extension Garnish {
    var displayName: String { L(rawValue) }
}

extension IngredientCategory {
    var displayName: String { L(rawValue) }
}

extension Ingredient {
    var displayName: String { L(koreanName) }
    /// 한국어 화면에서만 함께 보이는 영어 원어.
    var originalName: String? { AppLanguage.isKorean ? rawValue : nil }

    func matches(_ text: String) -> Bool {
        displayName.localizedCaseInsensitiveContains(text) || rawValue.localizedCaseInsensitiveContains(text)
    }
}

extension Cocktail {
    /// 한국어 화면은 한글 이름, 그 밖은 영어 이름.
    var displayName: String { AppLanguage.isKorean ? name : englishName }
    /// 한국어 화면에서만 함께 보이는 영어 이름.
    var originalName: String? { AppLanguage.isKorean ? englishName : nil }
    var localizedTip: String? { tip.map(L) }
}
