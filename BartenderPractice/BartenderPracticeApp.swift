import SwiftUI
import LeeoKit

@main
struct BartenderPracticeApp: App {
    @StateObject private var history = HistoryStore()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    init() {
        LeeoKit.bootstrap(BartenderSpec.self)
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
            } else {
                OnboardingView { completed, start in
                    LeeoAnalyticsCenter.track(.custom(name: completed ? "onboarding_completed" : "onboarding_skipped",
                                                      parameters: [:]))
                    ShortcutInbox.shared.pending = start
                    hasSeenOnboarding = true
                }
            }
        }
    }
}
