import SwiftUI
import LeeoKit

/// Glass → Ingredients → Method → Garnish → Score.
struct PracticeFlowView: View {
    enum Step: Int, CaseIterable {
        case glass, ingredients, method, garnish

        var title: String {
            switch self {
            case .glass: return String(localized: "잔 고르기")
            case .ingredients: return String(localized: "술·재료 고르기")
            case .method: return String(localized: "조주법 고르기")
            case .garnish: return String(localized: "가니쉬 고르기")
            }
        }
    }

    let cocktail: Cocktail
    var examMode: Bool = false
    var onComplete: (Attempt, ScoreResult) -> Void = { _, _ in }

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var step: Step = .glass
    @State private var attempt = Attempt()
    @State private var result: ScoreResult?
    @State private var showRecipeHint = false

    var body: some View {
        Group {
            if let result, !examMode {
                ResultView(cocktail: cocktail, attempt: attempt, result: result,
                           onRetry: reset,
                           onDone: { dismiss() })
            } else {
                stepContent
            }
        }
        .navigationTitle(examMode ? "모의고사" : "실습")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(!examMode && result == nil)
        .toolbar {
            if !examMode && result == nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: goBack) {
                        Label(step == .glass ? "나가기" : "이전", systemImage: "chevron.left")
                            .labelStyle(.titleAndIcon)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showRecipeHint = true
                    } label: {
                        Image(systemName: "lightbulb")
                    }
                    .accessibilityLabel("레시피 힌트")
                    .accessibilityInputLabels([Text("레시피 힌트"), Text("힌트")])
                }
            }
        }
        // 채점이 나오면 합격은 성공, 불합격은 실패 진동
        .sensoryFeedback(trigger: result) { _, new in
            new.map { $0.breakdown.isPassed ? .success : .error }
        }
        .sheet(isPresented: $showRecipeHint) {
            NavigationStack {
                RecipeDetailView(cocktail: cocktail, showsPracticeButton: false)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("닫기") { showRecipeHint = false }
                        }
                    }
            }
        }
    }

    // MARK: - Step layout

    private var stepContent: some View {
        VStack(spacing: 0) {
            header
            Divider()
            Group {
                switch step {
                case .glass: GlassPickerView(selection: $attempt.glass)
                case .ingredients: IngredientPickerView(attempt: $attempt)
                case .method: MethodPickerView(selection: $attempt.method)
                case .garnish: GarnishPickerView(selection: $attempt.garnish)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            footer
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("주문")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(BarPalette.sub)
                Text(cocktail.displayName)
                    .font(.title2.bold())
                if let original = cocktail.originalName {
                    Text(original)
                        .font(.body)
                        .foregroundStyle(BarPalette.sub)
                }
                Spacer()
            }
            HStack(spacing: 6) {
                ForEach(Step.allCases, id: \.rawValue) { s in
                    Capsule()
                        .fill(s.rawValue <= step.rawValue ? Color.accentColor : Color.secondary.opacity(0.25))
                        .frame(height: 4)
                }
            }
            Text("\(step.rawValue + 1)/\(Step.allCases.count)  \(step.title)")
                .font(.body.weight(.medium))
                .leeoRolling(step)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    private var footer: some View {
        HStack {
            Button(action: goBack) {
                Label("이전", systemImage: "chevron.left")
            }
            .disabled(step == .glass)

            Spacer()

            if step == .garnish {
                Button(action: submit) {
                    Label("채점하기", systemImage: "checkmark.seal.fill")
                        .fontWeight(.semibold)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSubmit)
            } else {
                Button {
                    withAnimation { step = Step(rawValue: step.rawValue + 1) ?? .garnish }
                } label: {
                    Label("다음", systemImage: "chevron.right")
                        .labelStyle(.titleAndIcon)
                        .fontWeight(.semibold)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canAdvance)
            }
        }
        .padding()
    }

    private var canAdvance: Bool {
        switch step {
        case .glass: return attempt.glass != nil
        case .ingredients: return !attempt.items.isEmpty
        case .method: return attempt.method != nil
        case .garnish: return true
        }
    }

    private var canSubmit: Bool {
        attempt.glass != nil && !attempt.items.isEmpty && attempt.method != nil && attempt.garnish != nil
    }

    private func submit() {
        let scored = Scorer.score(attempt, against: cocktail)
        result = scored
        LeeoAnalyticsCenter.track(.custom(name: "cocktail_scored", parameters: [:]))
        if !examMode {
            history.add(cocktail: cocktail, score: scored.breakdown, mode: .practice)
        }
        onComplete(attempt, scored)
    }

    /// Steps back one stage; on the first stage leaves the practice screen.
    private func goBack() {
        if let previous = Step(rawValue: step.rawValue - 1) {
            withAnimation { step = previous }
        } else if !examMode {
            dismiss()
        }
    }

    private func reset() {
        attempt = Attempt()
        result = nil
        step = .glass
    }
}

// MARK: - Glass picker

struct GlassPickerView: View {
    @Binding var selection: Glass?

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Glass.allCases) { glass in
                    let isSelected = selection == glass
                    Button {
                        selection = glass
                    } label: {
                        VStack(spacing: 8) {
                            GlassIcon(glass: glass, size: 56)
                                .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                            Text(glass.displayName)
                                .font(.body)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isSelected ? Color.accentColor.opacity(0.12) : Color(.secondarySystemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}

// MARK: - Ingredient picker

struct IngredientPickerView: View {
    @Binding var attempt: Attempt
    @State private var searchText = ""

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(BarPalette.sub)
                    TextField("재료 검색", text: $searchText)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(BarPalette.sub)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("검색어 지우기")
                    }
                }
            }

            if !attempt.items.isEmpty {
                Section {
                    ForEach(attempt.items, id: \.ingredient) { item in
                        selectedRow(item.ingredient)
                    }
                    .onDelete { offsets in
                        attempt.items.remove(atOffsets: offsets)
                    }
                } header: {
                    Text("선택한 재료 (\(attempt.items.count))").leeoRolling(attempt.items.count)
                }
            }

            ForEach(IngredientCategory.allCases) { category in
                let ingredients = filtered(in: category)
                if !ingredients.isEmpty {
                    Section(category.displayName) {
                        ForEach(ingredients) { ingredient in
                            Button {
                                withAnimation { attempt.toggle(ingredient) }
                            } label: {
                                HStack {
                                    Image(systemName: attempt.contains(ingredient) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(attempt.contains(ingredient) ? Color.accentColor : Color.secondary)
                                    VStack(alignment: .leading) {
                                        Text(ingredient.displayName)
                                        if let original = ingredient.originalName {
                                            Text(original)
                                                .font(.body)
                                                .foregroundStyle(BarPalette.sub)
                                        }
                                    }
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func filtered(in category: IngredientCategory) -> [Ingredient] {
        Ingredient.allCases.filter { ingredient in
            guard ingredient.category == category else { return false }
            guard !searchText.isEmpty else { return true }
            return ingredient.matches(searchText)
        }
    }

    private func selectedRow(_ ingredient: Ingredient) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(ingredient.displayName)
                if let original = ingredient.originalName {
                    Text(original)
                        .font(.body)
                        .foregroundStyle(BarPalette.sub)
                }
            }
            Spacer()
            Picker("용량", selection: Binding(
                get: { attempt.amount(for: ingredient) ?? .oneOz },
                set: { attempt.setAmount($0, for: ingredient) }
            )) {
                ForEach(Amount.allCases) { amount in
                    Text(amount.rawValue).tag(amount)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
        }
    }
}

// MARK: - Method picker

struct MethodPickerView: View {
    @Binding var selection: Method?

    var body: some View {
        List(Method.allCases) { method in
            Button {
                selection = method
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: selection == method ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selection == method ? Color.accentColor : Color.secondary)
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(method.displayName).font(.headline)
                        if let original = method.originalName {
                            Text(original).font(.body).foregroundStyle(BarPalette.sub)
                        }
                        Text(method.localizedDetail).font(.body).foregroundStyle(BarPalette.sub)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Garnish picker

struct GarnishPickerView: View {
    @Binding var selection: Garnish?

    var body: some View {
        List(Garnish.allCases) { garnish in
            Button {
                selection = garnish
            } label: {
                HStack {
                    Image(systemName: selection == garnish ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selection == garnish ? Color.accentColor : Color.secondary)
                    Text(garnish.displayName)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    NavigationStack {
        PracticeFlowView(cocktail: CocktailData.all[0])
            .environmentObject(HistoryStore())
    }
}
