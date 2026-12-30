import SwiftUI
import LeeoKit

struct RecipeListView: View {
    @State private var searchText = ""
    @State private var selectedBase: Base? = nil

    private var filtered: [Cocktail] {
        CocktailData.all.filter { cocktail in
            if let selectedBase, cocktail.base != selectedBase { return false }
            guard !searchText.isEmpty else { return true }
            return cocktail.name.localizedCaseInsensitiveContains(searchText)
                || cocktail.englishName.localizedCaseInsensitiveContains(searchText)
                || cocktail.items.contains { $0.ingredient.matches(searchText) }
        }
    }

    var body: some View {
        List {
            Section {
                BarPhoto(name: "RecipeListBar", height: 120)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        baseChip(nil, title: String(localized: "전체"))
                        ForEach(Base.allCases) { base in
                            baseChip(base, title: base.displayName)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            }

            Section {
                ForEach(filtered) { cocktail in
                    NavigationLink(value: Route.recipe(cocktail)) {
                        CocktailRow(cocktail: cocktail)
                    }
                }
            } header: {
                Text("\(filtered.count)종").leeoRolling(filtered.count)
            }
        }
        .searchable(text: $searchText, prompt: "칵테일 또는 재료 검색")
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .navigationTitle("레시피 40")
    }

    private func baseChip(_ base: Base?, title: String) -> some View {
        let isSelected = selectedBase == base
        return Button {
            selectedBase = base
        } label: {
            Text(title)
                .font(.body.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(isSelected ? BarPalette.ink : Color.secondary.opacity(0.15)))
                .foregroundStyle(isSelected ? BarPalette.paper : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct CocktailRow: View {
    let cocktail: Cocktail

    var body: some View {
        HStack(spacing: 12) {
            GlassIcon(glass: cocktail.glass, size: 36, lineWidth: 1.5)
                .foregroundStyle(BarPalette.sub)
                // 장식 그림 — 잔 이름은 레시피에서 글자로 읽는다.
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(cocktail.displayName).font(.headline)
                Text(([cocktail.originalName, cocktail.base.displayName, cocktail.method.rawValue] as [String?])
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.body)
                    .foregroundStyle(BarPalette.sub)
            }
        }
    }
}

struct RecipeDetailView: View {
    let cocktail: Cocktail
    var showsPracticeButton = true

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    GlassIcon(glass: cocktail.glass, size: 96, lineWidth: 2.5)
                        .foregroundStyle(Color.accentColor)
                    Text(cocktail.displayName).font(.title.bold())
                    if let original = cocktail.originalName {
                        Text(original).foregroundStyle(BarPalette.sub)
                    }
                    Text("\(cocktail.base.displayName) 베이스")
                        .font(.body)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.15)))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section("잔 · 조주법") {
                LabeledContent("Glass", value: cocktail.glass.displayName)
                LabeledContent("Method", value: cocktail.method.displayName)
            }

            Section("재료") {
                ForEach(Array(cocktail.items.enumerated()), id: \.offset) { index, item in
                    HStack {
                        Text("\(index + 1)")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(BarPalette.sub)
                            .frame(width: 18)
                        VStack(alignment: .leading) {
                            Text(item.ingredient.displayName)
                            if let original = item.ingredient.originalName {
                                Text(original)
                                    .font(.body)
                                    .foregroundStyle(BarPalette.sub)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(item.amount.rawValue).fontWeight(.medium)
                            if let note = item.note {
                                Text(note).font(.body).foregroundStyle(BarPalette.sub)
                            }
                        }
                    }
                }
            }

            Section("가니쉬") {
                Text(cocktail.garnish.displayName)
            }

            if let tip = cocktail.localizedTip {
                Section("팁") {
                    Label(tip, systemImage: "lightbulb")
                }
            }

            if showsPracticeButton {
                Section {
                    NavigationLink(value: Route.practice(cocktail)) {
                        Label("이 칵테일로 실습하기", systemImage: "play.fill")
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        // 레시피를 메모에 옮겨 적을 수 있게
        .textSelection(.enabled)
        .navigationTitle(cocktail.englishName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        RecipeListView()
            .navigationDestination(for: Route.self) { $0.destination }
            .environmentObject(HistoryStore())
    }
}
