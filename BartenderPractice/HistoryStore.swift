import Foundation
import Combine
import OSLog
import LeeoKit

struct PracticeRecord: Identifiable, Codable, Hashable {
    enum Mode: String, Codable { case practice, exam }

    let id: UUID
    let date: Date
    let cocktailID: String
    let score: ScoreBreakdown
    let mode: Mode

    var cocktail: Cocktail? { CocktailData.cocktail(id: cocktailID) }
}

@MainActor
final class HistoryStore: ObservableObject {
    /// 앱과 Siri · 단축어가 함께 보는 연습 기록.
    static let shared = HistoryStore()

    @Published private(set) var records: [PracticeRecord] = []

    private let key = "practice.history.v1"
    private let maxRecords = 300

    init() {
        load()
    }

    func add(cocktail: Cocktail, score: ScoreBreakdown, mode: PracticeRecord.Mode) {
        let record = PracticeRecord(id: UUID(), date: Date(), cocktailID: cocktail.id,
                                    score: score, mode: mode)
        records.insert(record, at: 0)
        if records.count > maxRecords { records = Array(records.prefix(maxRecords)) }
        save()
        // 한 잔을 끝까지 만들어 채점받았다 — 리뷰를 물어도 되는 때의 근거 (LeeoKit)
        LeeoEngagement.shared.registerSignificantEvent()
    }

    func clear() {
        records = []
        save()
    }

    // MARK: Stats

    var averageScore: Int? {
        guard !records.isEmpty else { return nil }
        return records.map(\.score.total).reduce(0, +) / records.count
    }

    var passRate: Int? {
        guard !records.isEmpty else { return nil }
        let passed = records.filter { $0.score.isPassed }.count
        return passed * 100 / records.count
    }

    /// Cocktails with the lowest average score — good candidates for the next practice.
    func weakest(limit: Int = 5) -> [(cocktail: Cocktail, average: Int)] {
        var sums: [String: (total: Int, count: Int)] = [:]
        for record in records {
            var entry = sums[record.cocktailID] ?? (0, 0)
            entry.total += record.score.total
            entry.count += 1
            sums[record.cocktailID] = entry
        }
        return sums.compactMap { id, entry -> (Cocktail, Int)? in
            guard let cocktail = CocktailData.cocktail(id: id) else { return nil }
            return (cocktail, entry.total / entry.count)
        }
        .sorted { $0.1 < $1.1 }
        .prefix(limit)
        .map { (cocktail: $0.0, average: $0.1) }
    }

    // MARK: Persistence

    private static let log = Logger(subsystem: "com.leeo.BartenderPractice", category: "history")

    /// 읽지 못한 기록의 원본을 두는 곳. 다음 저장이 빈 기록으로 덮어써도 원본은 남는다.
    private var unreadableKey: String { key + ".unreadable" }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key) else { return }
        do {
            records = try JSONDecoder().decode([PracticeRecord].self, from: data)
        } catch {
            Self.log.error("연습 기록을 읽지 못해 원본을 보존함: \(error.localizedDescription, privacy: .public)")
            // 처음 읽지 못한 원본을 지킨다 — 이미 보존해 둔 것이 있으면 덮지 않는다.
            if UserDefaults.standard.data(forKey: unreadableKey) == nil {
                UserDefaults.standard.set(data, forKey: unreadableKey)
            }
        }
    }

    private func save() {
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(records), forKey: key)
        } catch {
            Self.log.error("연습 기록을 저장하지 못함: \(error.localizedDescription, privacy: .public)")
        }
    }
}
