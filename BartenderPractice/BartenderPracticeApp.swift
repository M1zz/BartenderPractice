import SwiftUI
import LeeoKit

@main
struct BartenderPracticeApp: App {
    @StateObject private var history = HistoryStore.shared
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    init() {
        LeeoKit.bootstrap(BartenderSpec.self)
        #if DEBUG
        // `-ForceOnboarding`: 쓰던 사람이어도 안내를 띄운다. 출시 빌드에는 없다.
        if ProcessInfo.processInfo.arguments.contains("-ForceOnboarding") {
            UserDefaults.standard.set(false, forKey: "hasSeenOnboarding")
            return
        }
        #endif
        // 기록이 있는 기존 사용자는 이미 본 것으로 친다.
        if UserDefaults.standard.data(forKey: "practice.history.v1") != nil {
            UserDefaults.standard.set(true, forKey: "hasSeenOnboarding")
        }
    }

    /// 스크린샷 · 시험 실행에는 온보딩을 띄우지 않는다.
    private var isAutomatedLaunch: Bool {
        UserDefaults.standard.string(forKey: "ScreenshotScene") != nil
            || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || ProcessInfo.processInfo.arguments.contains("-UITesting")
    }

    var body: some Scene {
        WindowGroup {
            if hasSeenOnboarding || isAutomatedLaunch {
                HomeView()
                    .environmentObject(history)
                    // List section headers default to footnote size; keep them at headline or larger.
                    .headerProminence(.increased)
                    // 축하 · 업데이트 카드 · 추천은 온보딩이 끝난 뒤에만 붙는다.
                    .leeoCelebrations(appName: BartenderSpec.displayName)
                    // 보낸 의견에 답장이 오면 앱을 열 때 알려 준다
                    .leeoFeedbackReplyNotice(BartenderSpec.self)
                    // 연습을 마친 뒤 즐겁게 쓰는지 한 번 묻는다 (만족 → 리뷰, 아쉬움 → 의견)
                    .leeoSatisfactionCheck(BartenderSpec.self)
                    // 팁 상품을 불러오고 끝나지 않은 팁을 마저 센다.
                    .task { await BartenderSpec.tipJar.startStandalone() }
                    // 위젯을 누르면 오늘의 칵테일 연습으로
                    .onOpenURL { url in
                        if url == ExamPlan.todayURL { ShortcutInbox.shared.pending = .practice(ExamPlan.cocktail(on: .now)) }
                    }
                    // 매일 연습 알림을 앞으로 30일 치로 다시 채운다
                    .task { await StudyReminder.reschedule() }
                    // 시험 칵테일 40종을 Spotlight · Siri 가 이름으로 찾게
                    .task {
                        await CocktailEntity.reindex()
                        BartenderShortcuts.updateAppShortcutParameters()
                    }
            } else {
                OnboardingView { completed, start in
                    LeeoAnalyticsCenter.track(.custom(name: completed ? "onboarding_completed" : "onboarding_skipped",
                                                      parameters: [:]))
                    ShortcutInbox.shared.pending = start
                    hasSeenOnboarding = true
                }
                // 화면을 통째로 갈아 끼우는 안내라 LeeoKit 이 못 알아챈다 — 이번 실행에는 묻지 않게 알린다.
                .onAppear { LeeoPromptStage.shared.quietAsks() }
            }
        }
    }
}
