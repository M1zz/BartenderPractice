import SwiftUI
import LeeoKit

/// 새 만들기 화면: 위에 주문 전표가 있고 고를 때마다 네 칸이 채워진다.
/// 하나만 고르는 단계(잔 · 조주법 · 가니쉬)는 누르면 바로 다음 칸으로 가고, 여러 개 고르는 재료만 단추가 있다.
/// 채점과 기록은 지금 화면(`PracticeFlowView`)과 같은 `Scorer` · `HistoryStore` 를 쓴다.
struct OrderPracticeView: View {
    typealias Step = PracticeFlowView.Step

    var examMode = false
    var onComplete: (Attempt, ScoreResult) -> Void = { _, _ in }

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    /// 지금 받은 주문. "다음 주문" 을 누르면 이 화면에서 바로 바뀐다.
    @State private var cocktail: Cocktail
    @State private var step: Step = .glass
    @State private var attempt = Attempt()
    @State private var result: ScoreResult?
    @State private var showRecipeHint = false

    init(cocktail: Cocktail, examMode: Bool = false,
         onComplete: @escaping (Attempt, ScoreResult) -> Void = { _, _ in }) {
        _cocktail = State(initialValue: cocktail)
        self.examMode = examMode
        self.onComplete = onComplete
    }

    var body: some View {
        Group {
            if let result, !examMode {
                ScoreSheetView(cocktail: cocktail, attempt: attempt, result: result,
                               onRetry: reset, onNext: nextOrder)
            } else {
                stepContent
            }
        }
        .background(BarPalette.paper.ignoresSafeArea())
        .navigationTitle(examMode ? "모의고사" : "실습")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(!examMode)
        .toolbar {
            if !examMode {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Label(result == nil ? "그만하기" : "처음으로", systemImage: "chevron.left")
                            .labelStyle(.titleAndIcon)
                    }
                    .tint(BarPalette.ink)
                }
                if result == nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showRecipeHint = true } label: {
                            Image(systemName: "lightbulb")
                        }
                        .tint(BarPalette.ink)
                        .accessibilityLabel("레시피 힌트")
                        .accessibilityInputLabels([Text("레시피 힌트"), Text("힌트")])
                    }
                }
            }
        }
        // 채점이 나오면 합격은 성공, 불합격은 실패 진동
        .sensoryFeedback(trigger: result) { _, new in
            new.map { $0.breakdown.isPassed ? .success : .error }
        }
        .sheet(isPresented: $showRecipeHint) {
            NavigationStack {
                ScrollView {
                    TicketRecipe(cocktail: cocktail, caption: String(localized: "레시피 힌트"))
                        .padding(16)
                        .barColumn()
                }
                .background(BarPalette.paper.ignoresSafeArea())
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("닫기") { showRecipeHint = false }.tint(BarPalette.ink)
                    }
                }
            }
        }
        #if DEBUG
        .task { seedForScreenshot() }
        #endif
    }

    // MARK: - 단계

    private var stepContent: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ticket.id("ticket")
                    Text(stepCaption)
                        .font(.barMono)
                        .foregroundStyle(BarPalette.sub)
                    switch step {
                    case .glass: OrderGlassPicker(selection: attempt.glass) { attempt.glass = $0; advance() }
                    case .ingredients: OrderIngredientPicker(attempt: $attempt)
                    case .method: OrderMethodPicker(selection: attempt.method) { attempt.method = $0; advance() }
                    case .garnish: OrderGarnishPicker(selection: attempt.garnish) { attempt.garnish = $0; advance() }
                    }
                }
                .padding(16)
                .barColumn()
            }
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: step) { proxy.scrollTo("ticket", anchor: .top) }
        }
        .foregroundStyle(BarPalette.ink)
        .safeAreaInset(edge: .bottom) { stepButton }
    }

    private var stepCaption: LocalizedStringKey {
        switch step {
        case .glass: return "잔 · 하나를 고르세요"
        case .ingredients: return "재료 · 넣을 것을 모두 고르세요"
        case .method: return "조주법 · 하나를 고르세요"
        case .garnish: return "가니쉬 · 하나를 고르세요"
        }
    }

    /// 재료 단계에만 "재료 다 골랐어요" 가 있고, 네 칸이 모두 차면 "채점하기" 가 나온다.
    @ViewBuilder
    private var stepButton: some View {
        if allFilled {
            Button("채점하기", action: submit)
                .buttonStyle(BarButtonStyle(kind: .coral))
                .modifier(BottomButtonBar())
        } else if step == .ingredients {
            Button("재료 다 골랐어요", action: advance)
                .buttonStyle(BarButtonStyle(kind: .ink))
                .disabled(attempt.items.isEmpty)
                .modifier(BottomButtonBar())
        }
    }

    // MARK: - 주문 전표

    private var ticket: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("주문").font(.barMono).foregroundStyle(BarPalette.sub)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { ticketName }
                VStack(alignment: .leading, spacing: 0) { ticketName }
            }
            .padding(.bottom, 8)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            ForEach(Step.allCases, id: \.rawValue) { slot in
                Button { withAnimation(.easeInOut(duration: 0.2)) { step = slot } } label: {
                    TicketSlot(title: slotTitle(slot), value: slotValue(slot), isCurrent: slot == step)
                }
                .buttonStyle(.plain)
                .disabled(!canOpen(slot))
                .accessibilityHint(slot == step ? "" : "이 단계로 돌아가 고치기")
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .overlay(RoundedRectangle(cornerRadius: BarPalette.corner).strokeBorder(BarPalette.ink, lineWidth: 1.5))
    }

    @ViewBuilder
    private var ticketName: some View {
        Text(cocktail.displayName).font(.title2.weight(.heavy))
        if let original = cocktail.originalName {
            Text(original).font(.body).foregroundStyle(BarPalette.sub)
        }
    }

    private func slotTitle(_ slot: Step) -> String {
        switch slot {
        case .glass: return String(localized: "잔")
        case .ingredients: return String(localized: "재료")
        case .method: return String(localized: "조주법")
        case .garnish: return String(localized: "가니쉬")
        }
    }

    private func slotValue(_ slot: Step) -> String? {
        switch slot {
        case .glass: return attempt.glass?.displayName
        case .ingredients:
            guard !attempt.items.isEmpty else { return nil }
            return attempt.items.map { "\($0.ingredient.displayName) \($0.amount.rawValue)" }.joined(separator: ", ")
        case .method: return attempt.method?.displayName
        case .garnish: return attempt.garnish?.displayName
        }
    }

    // MARK: - 흐름

    private func isFilled(_ slot: Step) -> Bool {
        switch slot {
        case .glass: return attempt.glass != nil
        case .ingredients: return !attempt.items.isEmpty
        case .method: return attempt.method != nil
        case .garnish: return attempt.garnish != nil
        }
    }

    private var allFilled: Bool { Step.allCases.allSatisfy { isFilled($0) } }

    private var firstEmpty: Step? { Step.allCases.first { !isFilled($0) } }

    /// 이미 고른 칸과, 다음에 고를 칸만 열 수 있다.
    private func canOpen(_ slot: Step) -> Bool {
        isFilled(slot) || slot == firstEmpty
    }

    /// 아직 비어 있는 첫 칸으로 간다. 네 칸이 모두 찼으면 그 자리에 머물고 "채점하기" 가 나온다.
    private func advance() {
        guard let next = firstEmpty else { return }
        withAnimation(.easeInOut(duration: 0.2)) { step = next }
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

    private func reset() {
        attempt = Attempt()
        result = nil
        step = .glass
    }

    private func nextOrder() {
        if let next = CupBoard(records: history.records).nextOrder(excluding: cocktail) {
            cocktail = next
        }
        reset()
    }

    #if DEBUG
    /// 스크린샷용: `-ScreenshotScene ingredients` 는 재료 단계, `result` 는 채점표를 바로 보인다.
    private func seedForScreenshot() {
        guard !examMode, result == nil, attempt == Attempt() else { return }
        switch ScreenshotScene.current {
        case "ingredients":
            attempt.glass = cocktail.glass
            attempt.items = Array(cocktail.items.prefix(2))
            step = .ingredients
        case "result":
            var a = Attempt(glass: cocktail.glass, method: cocktail.method, items: cocktail.items, garnish: cocktail.garnish)
            if let last = a.items.indices.last {
                a.items[last] = RecipeItem(ingredient: a.items[last].ingredient, amount: .threeQuarterOz)
            }
            attempt = a
            result = Scorer.score(a, against: cocktail)
        default: break
        }
    }
    #endif
}

private struct BottomButtonBar: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .barColumn()
            .background(BarPalette.paper)
    }
}

/// 전표의 한 칸: 항목 이름, 고른 것, 지금 고르는 칸이면 "고르는 중".
private struct TicketSlot: View {
    let title: String
    let value: String?
    let isCurrent: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var titleWidth: CGFloat = 64

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Line().stroke(BarPalette.line, style: StrokeStyle(lineWidth: 1, dash: [4, 3])).frame(height: 1)
            Group {
                if typeSize.isAccessibilitySize {
                    // 큰 글씨에서는 이름과 고른 것을 위아래로 둔다.
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.barMono).foregroundStyle(BarPalette.sub)
                        if value != nil { valueText }
                        badge
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(title).font(.barMono).foregroundStyle(BarPalette.sub)
                            .frame(width: titleWidth, alignment: .leading)
                        valueText.frame(maxWidth: .infinity, alignment: .leading)
                        badge
                    }
                }
            }
            .padding(.vertical, 9)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue([value ?? String(localized: "비어 있음"), isCurrent ? String(localized: "고르는 중") : nil]
            .compactMap { $0 }.joined(separator: ", "))
    }

    private var valueText: some View {
        Text(value ?? " ")
            .font(.body.weight(.semibold))
            .lineLimit(2)
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private var badge: some View {
        if isCurrent {
            Text("고르는 중").font(.body.weight(.bold)).foregroundStyle(BarPalette.coral)
                .fixedSize()
        }
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// 고르는 칸의 테두리. 고른 것은 코랄 굵은 테, 나머지는 가는 줄.
private struct ChoiceBox: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .overlay(RoundedRectangle(cornerRadius: BarPalette.corner)
                .strokeBorder(isSelected ? BarPalette.coral : BarPalette.line, lineWidth: isSelected ? 2.5 : 1))
            .contentShape(Rectangle())
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - 잔

private struct OrderGlassPicker: View {
    let selection: Glass?
    var onPick: (Glass) -> Void

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 8)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Glass.allCases) { glass in
                let isSelected = selection == glass
                Button { onPick(glass) } label: {
                    VStack(spacing: 6) {
                        GlassIcon(glass: glass, size: 48, lineWidth: isSelected ? 2.5 : 1.5)
                            .foregroundStyle(isSelected ? BarPalette.coral : BarPalette.ink)
                        Text(glass.displayName)
                            .font(.body.weight(isSelected ? .bold : .regular))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(BarPalette.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112)
                    .padding(6)
                    .modifier(ChoiceBox(isSelected: isSelected))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 재료

private struct OrderIngredientPicker: View {
    @Binding var attempt: Attempt
    @State private var searchText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(BarPalette.sub)
                TextField("재료 검색", text: $searchText)
                    .autocorrectionDisabled()
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark").foregroundStyle(BarPalette.sub)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("검색어 지우기")
                }
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 44)
            .overlay(RoundedRectangle(cornerRadius: BarPalette.corner).strokeBorder(BarPalette.line, lineWidth: 1))

            if !attempt.items.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("선택한 재료 (\(attempt.items.count))").font(.barMono).foregroundStyle(BarPalette.sub)
                        .leeoRolling(attempt.items.count)
                        .padding(.bottom, 4)
                    ForEach(attempt.items, id: \.ingredient) { item in
                        selectedRow(item.ingredient)
                    }
                }
            }

            ForEach(IngredientCategory.allCases) { category in
                let ingredients = filtered(in: category)
                if !ingredients.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(category.displayName).font(.barMono).foregroundStyle(BarPalette.sub)
                        FlowLayout(spacing: 8) {
                            ForEach(ingredients) { ingredient in
                                chip(ingredient)
                            }
                        }
                    }
                }
            }
        }
    }

    private func chip(_ ingredient: Ingredient) -> some View {
        let isSelected = attempt.contains(ingredient)
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) { attempt.toggle(ingredient) }
        } label: {
            HStack(spacing: 4) {
                if isSelected { Image(systemName: "checkmark").font(.body.weight(.bold)) }
                Text(ingredient.displayName)
                    .font(.body.weight(isSelected ? .bold : .regular))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(isSelected ? BarPalette.coral : BarPalette.ink)
            .padding(.horizontal, 10)
            .frame(minHeight: 40)
            .modifier(ChoiceBox(isSelected: isSelected))
        }
        .buttonStyle(.plain)
        .accessibilityLabel([ingredient.displayName, ingredient.originalName].compactMap { $0 }.joined(separator: ", "))
    }

    private func filtered(in category: IngredientCategory) -> [Ingredient] {
        Ingredient.allCases.filter { ingredient in
            guard ingredient.category == category else { return false }
            guard !searchText.isEmpty else { return true }
            return ingredient.matches(searchText)
        }
    }

    private func selectedRow(_ ingredient: Ingredient) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(ingredient.displayName).font(.body.weight(.semibold))
                    if let original = ingredient.originalName {
                        Text(original).font(.body).foregroundStyle(BarPalette.sub)
                    }
                }
                Spacer(minLength: 4)
                Picker("용량", selection: Binding(
                    get: { attempt.amount(for: ingredient) ?? .oneOz },
                    set: { attempt.setAmount($0, for: ingredient) }
                )) {
                    ForEach(Amount.allCases) { amount in
                        Text(amount.rawValue).tag(amount)
                    }
                }
                .pickerStyle(.menu)
                .tint(BarPalette.coral)
                .accessibilityLabel("\(ingredient.displayName) 용량")
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { attempt.toggle(ingredient) }
                } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(BarPalette.sub)
                        .frame(minWidth: 36, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(ingredient.displayName) 빼기")
            }
            .padding(.vertical, 4)
            Rectangle().fill(BarPalette.line).frame(height: 1)
        }
    }
}

// MARK: - 조주법

private struct OrderMethodPicker: View {
    let selection: Method?
    var onPick: (Method) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Method.allCases) { method in
                let isSelected = selection == method
                Button { onPick(method) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(method.displayName).font(.headline)
                                .foregroundStyle(isSelected ? BarPalette.coral : BarPalette.ink)
                            if let original = method.originalName {
                                Text(original).font(.body).foregroundStyle(BarPalette.sub)
                            }
                        }
                        Text(method.localizedDetail).font(.body).foregroundStyle(BarPalette.sub)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .modifier(ChoiceBox(isSelected: isSelected))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 가니쉬

private struct OrderGarnishPicker: View {
    let selection: Garnish?
    var onPick: (Garnish) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Garnish.allCases) { garnish in
                let isSelected = selection == garnish
                Button { onPick(garnish) } label: {
                    HStack(spacing: 8) {
                        Text(garnish.displayName)
                            .font(.body.weight(isSelected ? .bold : .regular))
                            .foregroundStyle(isSelected ? BarPalette.coral : BarPalette.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if isSelected {
                            Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(BarPalette.coral)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .modifier(ChoiceBox(isSelected: isSelected))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
