import Foundation

final class ScoreManager {
    static let shared = ScoreManager()
    private init() {}

    private let topScoresKey = "ScoreManager.top3.v1"

    func loadTopScores() -> [Int] {
        let saved = UserDefaults.standard.array(forKey: topScoresKey) as? [Int] ?? []
        let sorted = saved.sorted(by: >)
        return Array(sorted.prefix(3))
    }

    @discardableResult
    func submit(score: Int) -> (topScores: [Int], rank: Int?) {
        var current = UserDefaults.standard.array(forKey: topScoresKey) as? [Int] ?? []
        current.append(score)
        let sorted = current.sorted(by: >)
        let top3 = Array(sorted.prefix(3))
        UserDefaults.standard.set(top3, forKey: topScoresKey)

        var rank: Int? = nil
        if let idx = sorted.firstIndex(where: { $0 == score }), idx < 3 {
            rank = idx + 1 // 1-based rank
        }
        return (top3, rank)
    }

    func reset() {
        UserDefaults.standard.removeObject(forKey: topScoresKey)
    }
}
