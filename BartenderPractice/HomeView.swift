import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var path: [Route] = []
    @State private var showClearConfirm = false
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인. 꺼져 있으면 지금 화면 그대로다.
    @AppStorage(NewDesign.key) private var newDesign = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if newDesign {
                    OrderHomeView(path: $path)
                } else {
                    currentHome
                }
            }
            // 첫 화면에는 앱 이름을 띄우지 않는다(모든 앱 공통). 제목 자리는 비워 둔다.
            .navigationTitle("")
            // 새 홈은 제 머리줄(이름 · 설정)을 직접 그린다.
            .toolbar(newDesign ? .hidden : .automatic, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: Route.settings) {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("설정")
                }
            }
            #if DEBUG
            .task {
                if let scene = ScreenshotScene.prepare(history: history) { path = scene }
            }
            #endif
            .onReceive(ShortcutInbox.shared.$pending.compactMap { $0 }) { route in
                path = [route]
                ShortcutInbox.shared.pending = nil
            }
            .navigationDestination(for: Route.self) { route in
                route.destination
            }
            .confirmationDialog("모든 연습 기록을 삭제할까요?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("삭제", role: .destructive) { history.clear() }
                Button("취소", role: .cancel) {}
            }
        }
        .tint(newDesign ? BarPalette.coral : nil)
    }

    // MARK: - 지금 화면 (새 디자인을 켜지 않았을 때)
    // 새 디자인을 모두에게 내는 배포에서 이 묶음과 ModeRow · StatTile 을 지운다.

    private var currentHome: some View {
        List {
            // 바 머리 그림 — 꾸밈이다. 칵테일 사진은 시험 규격(잔 · 가니쉬)과 어긋날 수 있어 쓰지 않는다.
            Section {
                BarPhoto(name: "HomeSqueeze", height: 170)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            Section {
                Button {
                    if let cocktail = CocktailData.all.randomElement() {
                        path.append(.practice(cocktail))
                    }
                } label: {
                    ModeRow(icon: "shuffle", color: .orange,
                            title: "랜덤 실습",
                            subtitle: "40종 중 한 잔을 무작위로 주문받습니다")
                }
                .accessibilityInputLabels([Text("랜덤 실습")])

                NavigationLink(value: Route.recipeList) {
                    ModeRow(icon: "list.bullet.rectangle", color: .blue,
                            title: "칵테일 골라서 실습",
                            subtitle: "레시피를 보고 원하는 칵테일로 연습")
                }
                .accessibilityInputLabels([Text("칵테일 골라서 실습"), Text("레시피")])

                NavigationLink(value: Route.mockExam) {
                    ModeRow(icon: "timer", color: .red,
                            title: "모의고사",
                            subtitle: "실제 시험처럼 3잔 · 7분")
                }
                .accessibilityInputLabels([Text("모의고사")])
            } header: {
                Text("실습")
            } footer: {
                Text("잔 → 술·재료 → 조주법 → 가니쉬 순서로 고르면 채점합니다.")
                    .font(.body)
                    .foregroundStyle(BarPalette.sub)
            }

            if !history.records.isEmpty {
                Section("나의 기록") {
                    HStack {
                        StatTile(title: "평균", value: String(localized: "\(history.averageScore ?? 0)점"))
                        StatTile(title: "합격률", value: (history.passRate ?? 0).formatted(.percent))
                        StatTile(title: "연습 횟수", value: String(localized: "\(history.records.count)회"))
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                let weak = history.weakest(limit: 3)
                if !weak.isEmpty {
                    Section("보강이 필요한 칵테일") {
                        ForEach(weak, id: \.cocktail.id) { item in
                            NavigationLink(value: Route.practice(item.cocktail)) {
                                HStack {
                                    CocktailRow(cocktail: item.cocktail)
                                    Spacer()
                                    PassScoreText(text: "평균 \(item.average)점",
                                                  isPassed: item.average >= ScoreBreakdown.passLine)
                                        .font(.body)
                                }
                            }
                        }
                    }
                }

                Section("최근 연습") {
                    ForEach(history.records.prefix(10)) { record in
                        if let cocktail = record.cocktail {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(cocktail.displayName)
                                    Text(record.date, format: .dateTime.month().day().hour().minute())
                                        .font(.body)
                                        .foregroundStyle(BarPalette.sub)
                                }
                                Spacer()
                                if record.mode == .exam {
                                    Text("모의고사")
                                        .font(.body)
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(Capsule().fill(Color.red.opacity(0.15)))
                                }
                                PassScoreText(text: "\(record.score.total)점", isPassed: record.score.isPassed)
                                    .fontWeight(.semibold)
                            }
                        }
                    }
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Label("기록 초기화", systemImage: "trash")
                    }
                }
            }

            Section {
                NavigationLink(value: Route.recipeList) {
                    Label("표준 레시피 40종 보기", systemImage: "book")
                }
            } footer: {
                Text("2025년 NCS 신기준 조주기능사 실기 표준 레시피를 기준으로 합니다. 시험 전 반드시 한국산업인력공단 공개문제의 최신 레시피를 확인하세요.")
                    .font(.body)
                    .foregroundStyle(BarPalette.sub)
            }
        }
    }
}

struct ModeRow: View {
    let icon: String
    let color: Color
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // 큰 글씨에서는 아이콘을 위에 두고 글자가 줄 폭을 다 쓰게 한다.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 14))
        layout {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(color))
                // 장식 아이콘 — 제목이 같은 뜻을 말한다.
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.body).foregroundStyle(BarPalette.sub)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct StatTile: View {
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold().monospacedDigit())
                .contentTransition(.numericText())
            // 세 칸이 한 줄에 놓여 좁다. 긴 이름은 자간을 좁혀 한 줄에 담는다.
            Text(title)
                .font(.body)
                .foregroundStyle(BarPalette.sub)
                .lineLimit(1)
                .allowsTightening(true)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.1)))
    }
}

/// 바 분위기 사진 — 틀을 가득 채운다. 꾸밈이라 읽지 않는다. 출처는 docs/engineering/photo-credits.md.
struct BarPhoto: View {
    let name: String
    let height: CGFloat

    var body: some View {
        Color.clear
            .frame(height: height)
            .overlay { Image(name).resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityHidden(true)
    }
}

#Preview {
    HomeView()
        .environmentObject(HistoryStore())
}
