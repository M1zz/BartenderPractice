import SwiftUI
import LeeoKit

/// 새 홈: 큰 글자 한 줄이 답이고, 그 아래 40칸이 한 잔씩이다. 단추는 "주문 받기" 하나.
/// 지금 홈의 실습 방식 셋 · 기록 숫자 셋 · 보강 목록은 40칸과 주문 받기가 대신한다.
struct OrderHomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @Binding var path: [Route]
    @State private var opened: Cocktail?

    private var board: CupBoard { CupBoard(records: history.records) }

    var body: some View {
        let board = board
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                topBar
                headline(board)
                CupGrid(board: board) { opened = $0 }
                legend
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .barColumn()
        }
        .safeAreaInset(edge: .bottom) { actions(board) }
        // 피사계 심도: 레시피 시트가 뜬 동안 40칸이 뒤로 물러난다.
        .leeoDepth(opened != nil)
        .background(BarPalette.paper.ignoresSafeArea())
        .foregroundStyle(BarPalette.ink)
        .sheet(item: $opened) { cocktail in
            CupSheet(cocktail: cocktail, board: board) {
                opened = nil
                path.append(.practice(cocktail))
            }
        }
        #if DEBUG
        .task {
            if ScreenshotScene.current == "cell" { opened = CocktailData.cocktail(id: "mai-tai") }
        }
        #endif
    }

    private var topBar: some View {
        HStack {
            // 첫 화면에는 앱 이름을 띄우지 않는다. 큰 글자 답 한 줄부터 시작한다.
            Spacer()
            NavigationLink(value: Route.settings) {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundStyle(BarPalette.sub)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("설정")
        }
    }

    private func headline(_ board: CupBoard) -> some View {
        let ready = board.count(.ready), retry = board.count(.retry), notYet = board.count(.notYet)
        let total = CocktailData.all.count
        let detail: String
        switch (retry > 0, notYet > 0) {
        case (true, true): detail = String(localized: "\(retry)잔은 다시 봐야 하고, \(notYet)잔은 아직 안 만들어 봤어요")
        case (true, false): detail = String(localized: "\(retry)잔은 다시 봐야 해요")
        case (false, true): detail = String(localized: "\(notYet)잔은 아직 안 만들어 봤어요")
        case (false, false): detail = String(localized: "최근 두 번 모두 \(ScoreBreakdown.passLine)점 이상이에요")
        }
        return VStack(alignment: .leading, spacing: 4) {
            Text(ready == total ? "\(total)잔 모두 합격선" : "\(ready)잔은 합격선")
                .font(.largeTitle.weight(.heavy))
                .leeoRolling(ready)
            Text(detail)
                .font(.body)
                .foregroundStyle(BarPalette.sub)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 12) {
            FlowLayout(spacing: 14) {
                legendItem(.ready)
                legendItem(.retry)
                legendItem(.notYet)
            }
            .accessibilityHidden(true)
            rule

            // 칸이 작아 누르기 어려울 때를 위한 길: 베이스별 레시피 목록.
            NavigationLink(value: Route.recipeList) {
                HStack(spacing: 4) {
                    Text("목록으로 보기")
                    Image(systemName: "chevron.right").font(.body.weight(.semibold))
                }
                .font(.body)
                .foregroundStyle(BarPalette.sub)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
        }
    }

    private func legendItem(_ status: CupStatus) -> some View {
        HStack(spacing: 6) {
            CupCell(status: status).frame(width: 16, height: 16)
            Text(status.label).font(.body).foregroundStyle(BarPalette.sub)
        }
    }

    /// 합격선이 무엇인지 한 줄로. 한 번 잘 만든 잔이 왜 아직 초록이 아닌지 알 수 있게.
    private var rule: some View {
        Text("합격선은 최근 두 번 모두 \(ScoreBreakdown.passLine)점 이상인 잔이에요")
            .font(.body)
            .foregroundStyle(BarPalette.sub)
    }

    private func actions(_ board: CupBoard) -> some View {
        VStack(spacing: 0) {
            Button("주문 받기") {
                if let cocktail = board.nextOrder() { path.append(.practice(cocktail)) }
            }
            .buttonStyle(BarButtonStyle(kind: .coral))
            .accessibilityInputLabels([Text("주문 받기"), Text("주문")])
            .padding(.bottom, 10)

            Rectangle().fill(BarPalette.line).frame(height: 1)

            NavigationLink(value: Route.mockExam) {
                HStack {
                    Text("모의고사 · 3잔 7분").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(BarPalette.sub)
                }
                .foregroundStyle(BarPalette.ink)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .barColumn()
        .background(BarPalette.paper)
    }
}

// MARK: - 40칸

/// 한 칸 = 칵테일 하나. 채운 칸은 합격선, 굵은 테는 다시 볼 잔, 가는 테는 아직 안 만든 잔.
struct CupGrid: View {
    let board: CupBoard
    var onOpen: (Cocktail) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 8)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 5) {
            ForEach(CocktailData.all) { cocktail in
                let status = board.status(of: cocktail)
                Button { onOpen(cocktail) } label: {
                    CupCell(status: status)
                        .aspectRatio(1, contentMode: .fit)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(cocktail.displayName), \(status.label)")
                .accessibilityHint("레시피 보기")
            }
        }
        // iPad 에서 칸이 지나치게 커지지 않게.
        .frame(maxWidth: 440)
    }
}

struct CupCell: View {
    let status: CupStatus

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 3)
        switch status {
        case .ready: shape.fill(BarPalette.olive)
        case .retry: shape.strokeBorder(BarPalette.coral, lineWidth: 3)
        case .notYet: shape.strokeBorder(BarPalette.line, lineWidth: 1)
        }
    }
}

// MARK: - 칸을 눌렀을 때

/// 그 잔의 레시피와 "이 잔 만들기".
struct CupSheet: View {
    let cocktail: Cocktail
    let board: CupBoard
    var onPractice: () -> Void

    private var statusLine: String {
        let status = board.status(of: cocktail)
        let scores = board.recent[cocktail.id] ?? []
        guard !scores.isEmpty else { return status.label }
        let list = scores.map { String(localized: "\($0)점") }.joined(separator: ", ")
        return String(localized: "\(status.label) · 최근 \(list)")
    }

    var body: some View {
        ScrollView {
            TicketRecipe(cocktail: cocktail, caption: statusLine)
                .padding(16)
                .barColumn()
        }
        .safeAreaInset(edge: .bottom) {
            Button("이 잔 만들기", action: onPractice)
                .buttonStyle(BarButtonStyle(kind: .coral))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .barColumn()
                .background(BarPalette.paper)
        }
        .background(BarPalette.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// 전표 모양으로 적은 레시피 한 장. 칸을 눌렀을 때와 만들기 화면의 힌트에서 쓴다.
struct TicketRecipe: View {
    let cocktail: Cocktail
    var caption: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(caption)
                .font(.barMono)
                .foregroundStyle(BarPalette.sub)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(cocktail.displayName).font(.title.weight(.heavy))
                if let original = cocktail.originalName {
                    Text(original).font(.body).foregroundStyle(BarPalette.sub)
                }
            }
            .padding(.top, 2)
            .padding(.bottom, 12)

            row("잔") {
                HStack(spacing: 10) {
                    GlassIcon(glass: cocktail.glass, size: 32, lineWidth: 1.5)
                        .accessibilityHidden(true)
                    Text(cocktail.glass.displayName)
                }
            }
            row("재료") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(cocktail.items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(item.ingredient.displayName)
                                if let original = item.ingredient.originalName {
                                    Text(original).foregroundStyle(BarPalette.sub)
                                }
                            }
                            Spacer(minLength: 8)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(item.amount.rawValue).font(.barMono.weight(.semibold))
                                if let note = item.note {
                                    Text(note).foregroundStyle(BarPalette.sub)
                                }
                            }
                        }
                    }
                }
            }
            row("조주법") { Text(cocktail.method.displayName) }
            row("가니쉬") { Text(cocktail.garnish.displayName) }
            if let tip = cocktail.localizedTip {
                row("팁") { Text(tip) }
            }
        }
        .font(.body)
        .foregroundStyle(BarPalette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        // 레시피를 메모에 옮겨 적을 수 있게
        .textSelection(.enabled)
    }

    private func row<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(BarPalette.line).frame(height: 1)
            Group {
                if typeSize.isAccessibilitySize {
                    // 큰 글씨에서는 이름과 내용을 위아래로 둔다.
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.barMono).foregroundStyle(BarPalette.sub)
                        content()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(title).font(.barMono).foregroundStyle(BarPalette.sub)
                            .frame(width: 64, alignment: .leading)
                        content().frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.vertical, 10)
        }
    }
}

// MARK: - 연습 기록 (설정에서 연다)

/// 지금 홈에 있던 기록 숫자 셋 · 최근 연습 · 기록 초기화가 옮겨 온 곳.
struct OrderHistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var showClearConfirm = false

    var body: some View {
        List {
            if !history.records.isEmpty {
                Section {
                    LabeledContent("평균", value: String(localized: "\(history.averageScore ?? 0)점"))
                    LabeledContent("합격률", value: (history.passRate ?? 0).formatted(.percent))
                    LabeledContent("연습 횟수", value: String(localized: "\(history.records.count)회"))
                }
                Section("최근 연습") {
                    ForEach(history.records.prefix(30)) { record in
                        if let cocktail = record.cocktail {
                            HStack(spacing: 10) {
                                BarMark(isCorrect: record.score.isPassed)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(record.mode == .exam ? String(localized: "\(cocktail.displayName) · 모의고사") : cocktail.displayName)
                                    Text(record.date, format: .dateTime.month().day().hour().minute())
                                        .foregroundStyle(BarPalette.sub)
                                }
                                Spacer()
                                Text("\(record.score.total)점").font(.barMono.weight(.semibold))
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                Section {
                    Button("기록 초기화", role: .destructive) { showClearConfirm = true }
                }
            }
        }
        .overlay {
            if history.records.isEmpty {
                ContentUnavailableView("아직 기록이 없어요", systemImage: "wineglass",
                                       description: Text("한 잔을 만들어 채점받으면 여기에 쌓여요."))
            }
        }
        .navigationTitle("연습 기록")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("모든 연습 기록을 삭제할까요?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("삭제", role: .destructive) { history.clear() }
            Button("취소", role: .cancel) {}
        }
    }
}
