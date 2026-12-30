import SwiftUI
import LeeoKit

/// 새 채점 화면: 채점표 한 장. 큰 점수와 합격 여부, 네 줄의 점수, 틀린 줄에만 내가 고른 것과 정답.
struct ScoreSheetView: View {
    let cocktail: Cocktail
    let attempt: Attempt
    let result: ScoreResult
    /// 둘 다 없으면 아래 단추 없이 채점표만 보인다(모의고사에서 한 잔을 펼쳐 볼 때).
    var onRetry: (() -> Void)? = nil
    var onNext: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScoreSheetHeader(caption: String(localized: "채점표 · \(cocktail.displayName)"), score: result.breakdown.total,
                                 isPassed: result.breakdown.isPassed)
                    .padding(.bottom, 12)
                    // 컷의 호흡: 점수가 먼저, 네 줄이 차례로 뒤따른다.
                    .leeoStagger(0)

                ScoreSheetRow(title: "잔", points: result.breakdown.glass, max: ScoreBreakdown.glassMax,
                              lines: compare(chosen: attempt.glass?.displayName, expected: cocktail.glass.displayName,
                                             isCorrect: result.breakdown.glass == ScoreBreakdown.glassMax))
                    .leeoStagger(1)
                ScoreSheetRow(title: "조주법", points: result.breakdown.method, max: ScoreBreakdown.methodMax,
                              lines: compare(chosen: attempt.method?.displayName, expected: cocktail.method.displayName,
                                             isCorrect: result.breakdown.method == ScoreBreakdown.methodMax))
                    .leeoStagger(2)
                ScoreSheetRow(title: "재료", points: result.breakdown.ingredients, max: ScoreBreakdown.ingredientsMax,
                              lines: ingredientLines)
                    .leeoStagger(3)
                ScoreSheetRow(title: "가니쉬", points: result.breakdown.garnish, max: ScoreBreakdown.garnishMax,
                              lines: compare(chosen: attempt.garnish?.displayName, expected: cocktail.garnish.displayName,
                                             isCorrect: result.breakdown.garnish == ScoreBreakdown.garnishMax))
                    .leeoStagger(4)
                Rectangle().fill(BarPalette.line).frame(height: 1)

                if result.breakdown.ingredients < ScoreBreakdown.ingredientsMax {
                    Text("재료 1개당 이름 50% + 용량 50%. 레시피에 없는 재료는 1개당 5점 감점.")
                        .font(.body)
                        .foregroundStyle(BarPalette.sub)
                        .padding(.top, 12)
                }
                if let tip = cocktail.localizedTip {
                    Text("팁 · \(tip)")
                        .font(.body)
                        .foregroundStyle(BarPalette.sub)
                        .padding(.top, 12)
                }
            }
            .padding(16)
            .barColumn()
        }
        .foregroundStyle(BarPalette.ink)
        .background(BarPalette.paper.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if let onRetry, let onNext {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { buttons(onRetry: onRetry, onNext: onNext) }
                    VStack(spacing: 8) { buttons(onRetry: onRetry, onNext: onNext) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .barColumn()
                .background(BarPalette.paper)
            }
        }
        .navigationTitle("채점 결과")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func buttons(onRetry: @escaping () -> Void, onNext: @escaping () -> Void) -> some View {
        Button("이 잔 다시", action: onRetry).buttonStyle(BarButtonStyle(kind: .outline))
        Button("다음 주문", action: onNext).buttonStyle(BarButtonStyle(kind: .coral))
    }

    /// 맞은 줄은 정답만, 틀린 줄은 내가 고른 것과 정답.
    private func compare(chosen: String?, expected: String, isCorrect: Bool) -> [ScoreSheetRow.Line] {
        if isCorrect { return [.init(text: expected, isAnswer: false)] }
        return [.init(text: String(localized: "선택: \(chosen ?? String(localized: "고르지 않음"))"), isAnswer: false),
                .init(text: String(localized: "정답: \(expected)"), isAnswer: true)]
    }

    private var ingredientLines: [ScoreSheetRow.Line] {
        let wrong = result.checks.filter { $0.status != .correct }
        if wrong.isEmpty {
            let all = cocktail.items.map { "\($0.ingredient.displayName) \($0.amount.rawValue)" }.joined(separator: ", ")
            return [.init(text: all, isAnswer: false)]
        }
        return wrong.map { check in
            let name = check.ingredient.displayName
            let chosen = check.chosen?.rawValue ?? "", expected = check.expected?.rawValue ?? ""
            switch check.status {
            case .wrongAmount:
                return .init(text: String(localized: "\(name): \(chosen) 로 골랐어요 → 정답 \(expected)"), isAnswer: true)
            case .missing:
                return .init(text: String(localized: "\(name): 빠졌어요 → 정답 \(expected)"), isAnswer: true)
            case .extra, .correct:
                return .init(text: String(localized: "\(name): 레시피에 없는 재료 (−5점)"), isAnswer: true)
            }
        }
    }
}

/// 채점표 머리: 작은 이름, 큰 점수, 합격 여부, 합격선.
struct ScoreSheetHeader: View {
    let caption: String
    let score: Int
    let isPassed: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 60

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(caption).font(.barMono).foregroundStyle(BarPalette.sub)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    scoreText
                    verdict
                    Spacer(minLength: 8)
                    passLine
                }
                VStack(alignment: .leading, spacing: 0) {
                    scoreText
                    verdict
                    passLine
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption), \(score)점, \(isPassed ? String(localized: "합격") : String(localized: "불합격")), 합격선 \(ScoreBreakdown.passLine)점")
        .accessibilityAddTraits(.isHeader)
    }

    private var scoreText: some View {
        Text("\(score)")
            .font(.system(size: scoreSize, weight: .heavy))
            .monospacedDigit()
            .foregroundStyle(BarPalette.ink)
    }

    private var verdict: some View {
        Text(isPassed ? "합격" : "불합격")
            .font(.title2.weight(.bold))
            .foregroundStyle(isPassed ? BarPalette.olive : BarPalette.coral)
    }

    private var passLine: some View {
        Text("합격선 \(ScoreBreakdown.passLine)점").font(.body).foregroundStyle(BarPalette.sub)
    }
}

/// 채점표 한 줄: 맞음 · 틀림 표시, 항목 이름, 내용, 점수.
struct ScoreSheetRow: View {
    struct Line: Hashable {
        let text: String
        /// 정답을 알려 주는 줄은 진한 글자로 적는다.
        let isAnswer: Bool
    }

    let title: LocalizedStringKey
    let points: Int
    let max: Int
    var lines: [Line] = []
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var markWidth: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(BarPalette.line).frame(height: 1)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                BarMark(isCorrect: points == max)
                    .frame(width: markWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    ForEach(lines, id: \.self) { line in
                        Text(line.text)
                            .font(.body)
                            .foregroundStyle(line.isAnswer ? BarPalette.ink : BarPalette.sub)
                    }
                    // 큰 글씨에서는 점수를 내용 아래에 둔다.
                    if typeSize.isAccessibilitySize { score }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !typeSize.isAccessibilitySize { score }
            }
            .padding(.vertical, 12)
        }
        .accessibilityElement(children: .combine)
    }

    private var score: some View {
        (Text("\(points)").fontWeight(.bold) + Text(" / \(max)").foregroundColor(BarPalette.sub))
            .font(.barMono)
            .fixedSize()
    }
}

// MARK: - 모의고사

/// 모의고사 위 막대: 몇 번째 잔인지, 남은 시간, 석 잔의 이름.
struct OrderExamBar: View {
    let entries: [MockExamView.Entry]
    let currentIndex: Int
    let remaining: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(currentIndex + 1) / \(entries.count)잔").font(.barMono.weight(.semibold))
                    .leeoRolling(currentIndex)
                Spacer()
                Label(String(format: "%d:%02d", remaining / 60, remaining % 60), systemImage: "timer")
                    .font(.barMono.weight(.bold))
                    .foregroundStyle(remaining <= 60 ? BarPalette.coral : BarPalette.ink)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(reduceMotion ? nil : .default, value: remaining)
                    .accessibilityLabel("남은 시간 \(remaining / 60)분 \(remaining % 60)초")
            }
            FlowLayout(spacing: 6) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: 4) {
                        if entry.result != nil {
                            Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(BarPalette.olive)
                        }
                        Text(entry.cocktail.displayName)
                            .font(.body.weight(index == currentIndex ? .bold : .regular))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(RoundedRectangle(cornerRadius: BarPalette.corner)
                        .strokeBorder(index == currentIndex ? BarPalette.coral : BarPalette.line,
                                      lineWidth: index == currentIndex ? 2 : 1))
                }
            }
        }
        .foregroundStyle(BarPalette.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .barColumn()
        .background(BarPalette.paper)
        .overlay(alignment: .bottom) { Rectangle().fill(BarPalette.line).frame(height: 1) }
    }
}

/// 모의고사 채점표: 석 잔 평균과 잔마다 한 줄. 줄을 누르면 그 잔의 채점표가 열린다.
struct OrderExamSummary: View {
    let entries: [MockExamView.Entry]
    let average: Int
    let timedOut: Bool
    let elapsed: Int
    var onRestart: () -> Void
    var onHome: () -> Void
    @ScaledMetric(relativeTo: .body) private var markWidth: CGFloat = 20

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScoreSheetHeader(caption: String(localized: "채점표 · 모의고사"), score: average,
                                 isPassed: average >= ScoreBreakdown.passLine)
                Text(timedOut ? String(localized: "제한시간 7분 초과. 미완성 칵테일은 0점 처리")
                              : String(localized: "소요시간 \(String(format: "%d:%02d", elapsed / 60, elapsed % 60))"))
                    .font(.body)
                    .foregroundStyle(timedOut ? BarPalette.coral : BarPalette.sub)
                    .padding(.bottom, 12)

                ForEach(entries) { entry in
                    if let result = entry.result {
                        NavigationLink(value: Route.examResult(cocktail: entry.cocktail, attempt: entry.attempt,
                                                               result: result)) {
                            row(entry.cocktail, points: result.breakdown.total, detail: detail(result))
                        }
                        .buttonStyle(.plain)
                    } else {
                        row(entry.cocktail, points: 0, detail: String(localized: "미완성"))
                    }
                }
                Rectangle().fill(BarPalette.line).frame(height: 1)

                Text("3잔 평균 점수입니다. 실제 시험은 감독위원이 위생·동작·완성도까지 함께 평가합니다.")
                    .font(.body)
                    .foregroundStyle(BarPalette.sub)
                    .padding(.top, 12)
            }
            .padding(16)
            .barColumn()
        }
        .foregroundStyle(BarPalette.ink)
        .background(BarPalette.paper.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(spacing: 8) { buttons }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .barColumn()
            .background(BarPalette.paper)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("홈으로", action: onHome).buttonStyle(BarButtonStyle(kind: .outline))
        Button("새 모의고사", action: onRestart).buttonStyle(BarButtonStyle(kind: .coral))
    }

    /// 틀린 항목 이름만 짧게. 자세한 것은 줄을 눌러 그 잔의 채점표에서 본다.
    private func detail(_ result: ScoreResult) -> String {
        let b = result.breakdown
        let wrong = [b.glass < ScoreBreakdown.glassMax ? String(localized: "잔") : nil,
                     b.method < ScoreBreakdown.methodMax ? String(localized: "조주법") : nil,
                     b.ingredients < ScoreBreakdown.ingredientsMax ? String(localized: "재료") : nil,
                     b.garnish < ScoreBreakdown.garnishMax ? String(localized: "가니쉬") : nil].compactMap { $0 }
        return wrong.isEmpty ? String(localized: "모두 맞음")
                             : String(localized: "틀린 곳: \(wrong.joined(separator: " · "))")
    }

    private func row(_ cocktail: Cocktail, points: Int, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(BarPalette.line).frame(height: 1)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                BarMark(isCorrect: points >= ScoreBreakdown.passLine)
                    .frame(width: markWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(cocktail.displayName).font(.headline)
                    Text(detail).font(.body).foregroundStyle(BarPalette.sub)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(points)점").font(.barMono.weight(.bold)).fixedSize()
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .accessibilityElement(children: .combine)
    }
}
