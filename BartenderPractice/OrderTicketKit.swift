import SwiftUI
import LeeoKit

// 새 디자인 "주문 전표와 채점표" 가 함께 쓰는 것: 스위치, 색, 40잔의 상태, 단추 모양.
// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 을 켰을 때만 보인다. 기본 화면은 이 파일을 쓰지 않는다.

enum NewDesign {
    static let id = "design.new"
    static let key = LeeoPreview.key(id)
    static var isOn: Bool { LeeoPreview.isOn(id) }
}

/// 스위치에 따라 새 화면과 지금 화면 가운데 하나를 보인다.
struct DesignSwitch<New: View, Current: View>: View {
    @AppStorage(NewDesign.key) private var isOn = false
    @ViewBuilder var new: () -> New
    @ViewBuilder var current: () -> Current

    var body: some View {
        if isOn { new() } else { current() }
    }
}

// MARK: - 색

/// 흰 종이, 자두 먹색 글자, 코랄(지금 만들 잔 · 다시 볼 것), 올리브 초록(합격선 · 맞음).
/// 라이트 · 다크 · 고대비 값은 Assets.xcassets 의 Bar*.colorset 에 있다.
enum BarPalette {
    static let paper = Color("BarPaper")
    static let ink = Color("BarInk")
    static let sub = Color("BarSub")
    static let line = Color("BarLine")
    static let coral = Color("BarCoral")
    static let olive = Color("BarOlive")
    /// 코랄로 꽉 채운 단추 위의 글자.
    static let onCoral = Color("BarOnCoral")

    static let corner: CGFloat = 4
}

// MARK: - 40잔의 상태

enum CupStatus {
    /// 합격선을 넘은 잔
    case ready
    /// 다시 볼 잔
    case retry
    /// 아직 안 만든 잔
    case notYet

    var label: String {
        switch self {
        case .ready: return String(localized: "합격선")
        case .retry: return String(localized: "다시 볼 잔")
        case .notYet: return String(localized: "아직 안 만든 잔")
        }
    }
}

/// 기록에서 읽은 40잔 한 판. 기록 저장 형식은 그대로 두고 읽기만 한다.
struct CupBoard {
    /// 합격선을 따질 때 보는 최근 기록의 수.
    static let window = 2

    /// 잔마다 가장 최근 점수들(최근 것이 앞, 많아야 `window` 개).
    let recent: [String: [Int]]

    init(records: [PracticeRecord]) {
        var recent: [String: [Int]] = [:]
        // records 는 최근 것이 앞에 있다.
        for record in records where recent[record.cocktailID, default: []].count < Self.window {
            recent[record.cocktailID, default: []].append(record.score.total)
        }
        self.recent = recent
    }

    /// 합격선의 기준은 이 함수 한 곳에 있다: 그 잔의 가장 최근 두 번 점수가 모두 60점 이상.
    /// 한 번만 만들어 봤거나 최근 두 번 가운데 하나라도 60점 미만이면 다시 볼 잔이다.
    static func status(recentScores scores: [Int]) -> CupStatus {
        guard !scores.isEmpty else { return .notYet }
        let passedAll = scores.count >= window && scores.prefix(window).allSatisfy { $0 >= ScoreBreakdown.passLine }
        return passedAll ? .ready : .retry
    }

    func status(of cocktail: Cocktail) -> CupStatus {
        Self.status(recentScores: recent[cocktail.id] ?? [])
    }

    func count(_ status: CupStatus) -> Int {
        CocktailData.all.filter { self.status(of: $0) == status }.count
    }

    /// 주문 받기: 다시 볼 잔과 아직 안 만든 잔을 먼저 내고, 모두 합격선이면 40잔에서 고르게 낸다.
    func nextOrder(excluding current: Cocktail? = nil) -> Cocktail? {
        let others = CocktailData.all.filter { $0.id != current?.id }
        let waiting = others.filter { status(of: $0) != .ready }
        return (waiting.isEmpty ? others : waiting).randomElement()
    }
}

// MARK: - 단추와 글자 모양

struct BarButtonStyle: ButtonStyle {
    enum Kind { case coral, ink, outline }
    var kind: Kind = .coral
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .foregroundStyle(foreground)
            .background(RoundedRectangle(cornerRadius: BarPalette.corner).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: BarPalette.corner)
                .strokeBorder(BarPalette.ink, lineWidth: kind == .outline ? 1.5 : 0))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.35)
            .contentShape(Rectangle())
    }

    private var foreground: Color {
        switch kind {
        case .coral: return BarPalette.onCoral
        case .ink: return BarPalette.paper
        case .outline: return BarPalette.ink
        }
    }

    private var fill: Color {
        switch kind {
        case .coral: return BarPalette.coral
        case .ink: return BarPalette.ink
        case .outline: return .clear
        }
    }
}

extension Font {
    /// 전표의 항목 이름과 숫자에 쓰는 글자. 숫자만 폭을 맞춘다(한글을 고정폭으로 쓰면 띄어쓰기가 벌어진다).
    static let barMono = Font.body.monospacedDigit()
}

/// 넓은 화면(iPad)에서 내용이 지나치게 퍼지지 않게 가운데로 모은다.
struct BarColumn: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    func barColumn() -> some View { modifier(BarColumn()) }
}

/// 맞음 · 틀림 표시. 색과 함께 모양(체크 · 엑스)으로도 구분한다.
struct BarMark: View {
    let isCorrect: Bool

    var body: some View {
        Image(systemName: isCorrect ? "checkmark" : "xmark")
            .font(.body.weight(.bold))
            .foregroundStyle(isCorrect ? BarPalette.olive : BarPalette.coral)
            .accessibilityLabel(isCorrect ? "맞음" : "틀림")
    }
}

/// 재료 칸처럼 길이가 다른 조각을 줄을 바꿔 가며 늘어놓는다.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(width: bounds.width, subviews: subviews).frames
        for (subview, frame) in zip(subviews, frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + rowHeight), frames)
    }
}
