import SwiftUI
import LeeoKit

/// 첫 실행 2단계 — ① 드라이 마티니 한 잔을 실제 채점기로 맛보기 ② 실습 · 모의고사로 시작.
/// 맛보기 점수는 기록에 남기지 않는다(샘플이다).
struct OnboardingView: View {
    /// 끝까지 가면 `true`, 건너뛰면 `false`. 시작할 화면이 있으면 함께 넘긴다.
    let onFinish: (_ completed: Bool, _ start: Route?) -> Void

    private enum Step { case taste, start }

    @State private var step: Step = .taste
    @State private var attempt = Attempt(items: OnboardingView.sample.items)
    @State private var result: ScoreResult?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 맛보기 주문 — 시험 40종 중 가장 잘 알려진 한 잔.
    static let sample = CocktailData.cocktail(id: "dry-martini")!
    private let glasses: [Glass] = [.highball, .cocktail, .oldFashioned]
    private let methods: [Method] = [.shake, .build, .stir]
    private let garnishes: [Garnish] = [.cherry, .greenOlive, .lemonPeelTwist]

    var body: some View {
        NavigationStack {
            ScrollView {
                Group {
                    switch step {
                    case .taste: tasteStep
                    case .start: startStep
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding()
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .animation(reduceMotion ? nil : .easeInOut, value: step)
            .animation(reduceMotion ? nil : .easeInOut, value: result)
            .toolbar {
                if step != .start {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("건너뛰기") { onFinish(false, nil) }
                    }
                }
            }
        }
    }

    // MARK: - ① 맛보기

    private var tasteStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            BarPhoto(name: "OnboardingShaker", height: 160)
            VStack(alignment: .leading, spacing: 6) {
                Text("1/2").font(.body.weight(.semibold)).foregroundStyle(BarPalette.sub)
                    .accessibilityLabel("2단계 중 1단계")
                Text("주문이 들어왔어요").font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("**\(Self.sample.displayName)** 한 잔. 잔 · 조주법 · 가니쉬를 골라 보세요. 재료는 이번만 채워 뒀어요.")
                    .foregroundStyle(BarPalette.sub)
            }

            question("잔", options: glasses, selected: attempt.glass, label: { $0.displayName },
                     icon: { AnyView(GlassIcon(glass: $0, size: 28)) }) { attempt.glass = $0 }
            question("조주법", options: methods, selected: attempt.method, label: { $0.displayName }) { attempt.method = $0 }
            question("가니쉬", options: garnishes, selected: attempt.garnish, label: { $0.displayName }) { attempt.garnish = $0 }

            if let result { scoreCard(result) }
        }
    }

    private func question<T: Hashable>(_ title: LocalizedStringKey, options: [T], selected: T?,
                                       label: @escaping (T) -> String,
                                       icon: ((T) -> AnyView)? = nil,
                                       pick: @escaping (T) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(options, id: \.self) { option in
                let isSelected = selected == option
                let isWrong = result != nil && isSelected && !isAnswer(option)
                Button {
                    pick(option)
                    result = nil
                } label: {
                    HStack(spacing: 12) {
                        if let icon { icon(option).foregroundStyle(isSelected ? Color.accentColor : .primary) }
                        Text(label(option)).foregroundStyle(.primary).multilineTextAlignment(.leading)
                        Spacer()
                        if result != nil && isAnswer(option) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        } else if isWrong {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                        } else {
                            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(isSelected ? Color.accentColor.opacity(0.12) : Color(.secondarySystemBackground)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // 채점했을 때 틀리게 고른 칸만 살짝 흔든다.
                .leeoShake(trigger: result, when: isWrong)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func isAnswer<T: Hashable>(_ option: T) -> Bool {
        let c = Self.sample
        return (option as? Glass) == c.glass || (option as? Method) == c.method || (option as? Garnish) == c.garnish
    }

    private func scoreCard(_ result: ScoreResult) -> some View {
        let b = result.breakdown
        return VStack(spacing: 6) {
            Text("\(b.total)점")
                .font(.system(size: 48, weight: .bold).monospacedDigit())
                .foregroundStyle(b.isPassed ? Color.green : Color.red)
            Text(b.isPassed ? "합격선(60점)을 넘었어요" : "합격선은 60점이에요. 초록 표시가 정답이에요")
                .multilineTextAlignment(.center)
                .foregroundStyle(BarPalette.sub)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.secondary.opacity(0.1)))
        .accessibilityElement(children: .combine)
    }

    // MARK: - ② 시작

    private var startStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            BarPhoto(name: "OnboardingLimes", height: 160)
            Text("2/2").font(.body.weight(.semibold)).foregroundStyle(BarPalette.sub)
                .accessibilityLabel("2단계 중 2단계")
            Text("이제 진짜 연습이에요").font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text("실습에서는 40종 중 한 잔을 받아 재료와 용량까지 직접 골라요. 점수는 기록에 남고, 자주 틀리는 칵테일을 홈에서 알려 드려요.")
                .foregroundStyle(BarPalette.sub)
            ModeRow(icon: "shuffle", color: .orange, title: "랜덤 실습", subtitle: "40종 중 한 잔을 무작위로 주문받습니다")
            ModeRow(icon: "timer", color: .red, title: "모의고사", subtitle: "실제 시험처럼 3잔 · 7분")
        }
    }

    // MARK: - 아래 단추

    private var bottomBar: some View {
        VStack(spacing: 10) {
            switch step {
            case .taste:
                if result == nil {
                    Button { result = Scorer.score(attempt, against: Self.sample) } label: {
                        Label("채점하기", systemImage: "checkmark.seal.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(attempt.glass == nil || attempt.method == nil || attempt.garnish == nil)
                } else {
                    Button { step = .start } label: {
                        Text("다음").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            case .start:
                Button {
                    onFinish(true, CocktailData.all.randomElement().map(Route.practice))
                } label: {
                    Label("랜덤 실습 시작", systemImage: "shuffle").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button { onFinish(true, .mockExam) } label: {
                    Text("모의고사 보기").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                Button("나중에") { onFinish(true, nil) }
            }
        }
        .controlSize(.large)
        .frame(maxWidth: 560)
        .padding()
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}

#Preview {
    OnboardingView { _, _ in }
}
