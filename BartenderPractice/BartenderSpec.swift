import Foundation
import LeeoKit

/// LeeoKit 계약 — 피드백 · 진단 · 정책 링크 · 로드맵의 단일 소스.
enum BartenderSpec: LeeoAppSpec {
    static let appName = "조주기능사실기"
    static let developerEmail = "leeo@kakao.com"

    /// 공용 피드백 허브. 권한은 BartenderPractice.entitlements 에 있다.
    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.BartenderPractice"
    )

    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: BartenderSpec.self)

    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/BartenderPractice/privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/BartenderPractice/support.html")!
    )

    /// 무료 앱. 기능은 팔지 않고 응원(팁)만 받는다.
    static let monetization = LeeoMonetization.free

    /// 개발자 응원(팁). 소모성 세 가지, 작은 것부터. 기능을 열지 않는다 — 무료 앱이라 혼자 돈다(`startStandalone`).
    @MainActor static let tipJar = LeeoTipJar(config: LeeoTipJarConfig(productIDs: [
        "com.leeo.BartenderPractice.tip.small", "com.leeo.BartenderPractice.tip.medium", "com.leeo.BartenderPractice.tip.large",
    ]))

    static let dataPromise = LeeoDataPromise(
        onDevice: [NSLocalizedString("연습 기록과 점수", comment: "Data promise")],
        worksOffline: true
    )

    static var roadmap: [LeeoRoadmapItem] {[
        // 새 짜임 "주문 전표와 채점표". 만드는 동안에는 스위치로 먼저 켜 볼 수 있다.
        .newDesign(),
        .init(id: "exam.widget", status: .building,
              title: NSLocalizedString("시험까지 남은 날과 오늘의 칵테일 위젯", comment: "Roadmap item"),
              detail: NSLocalizedString("홈 화면과 잠금 화면에서 하루 한 잔씩 떠올려 봐요.", comment: "Roadmap item detail")),
        .init(id: "exam.reminder", status: .building,
              title: NSLocalizedString("매일 연습 알림", comment: "Roadmap item"),
              detail: NSLocalizedString("정한 시각에 오늘의 칵테일을 물어봐요. 시험 날까지만 보내요.", comment: "Roadmap item detail")),
        .init(id: "onboarding", status: .shipped("2026.50.1"),
              title: NSLocalizedString("처음 열 때 한 잔 맛보기", comment: "Roadmap item"),
              detail: NSLocalizedString("처음 열면 드라이 마티니 한 잔을 골라 바로 채점받아 봐요.", comment: "Roadmap item detail")),
        .init(id: "practice.wrongOnly", status: .planned,
              title: NSLocalizedString("틀린 칵테일만 다시 풀기", comment: "Roadmap item"),
              detail: NSLocalizedString("자주 틀리는 잔만 모아 집중해서 연습해요.", comment: "Roadmap item detail")),
        .init(id: "recipe.flashcards", status: .planned,
              title: NSLocalizedString("레시피 암기 카드", comment: "Roadmap item"),
              detail: NSLocalizedString("카드를 넘기며 재료와 용량을 빠르게 외워요.", comment: "Roadmap item detail")),
    ]}
}
