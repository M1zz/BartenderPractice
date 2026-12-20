import SwiftUI
import LeeoKit

struct SettingsView: View {
    @AppStorage(NewDesign.key) private var newDesign = false

    var body: some View {
        List {
            // 새 홈에는 기록 목록이 없어서, 기록과 기록 초기화는 여기서 연다.
            if newDesign {
                Section {
                    NavigationLink("연습 기록") { OrderHistoryView() }
                }
            }
            ExamPlanSection()
            Section {
                LeeoTipJarLink<BartenderSpec>(tipJar: BartenderSpec.tipJar)
            }
            Section {
                NavigationLink(LeeoRoadmapText.entry) { LeeoRoadmapView<BartenderSpec>() }
            }
            Section("지원") {
                LeeoSupportSection<BartenderSpec>()
                LeeoShareAppLink<BartenderSpec>()
            }
        }
        .navigationTitle("설정")
    }
}
