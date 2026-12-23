import SwiftUI
import LeeoKit

struct SettingsView: View {
    @AppStorage(NewDesign.key) private var newDesign = false

    var body: some View {
        List {
            // 요금제와 응원이 맨 위: 개발자 응원하기
            Section {
                LeeoTipJarLink<BartenderSpec>(tipJar: BartenderSpec.tipJar)
            } header: {
                Text(LeeoTipText.planSection)
            }
            // 새 홈에는 기록 목록이 없어서, 기록과 기록 초기화는 여기서 연다.
            if newDesign {
                Section {
                    NavigationLink("연습 기록") { OrderHistoryView() }
                }
            }
            ExamPlanSection()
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
