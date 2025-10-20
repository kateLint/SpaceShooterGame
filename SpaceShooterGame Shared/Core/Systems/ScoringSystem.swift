import Foundation

final class ScoringSystem {
    private(set) var score: Int = 0
    private(set) var bestScore: Int = 0
    private(set) var combo: Double = 1.0
    var comboIncrement: Double = 0.1
    var comboDecayPerSecond: Double = 0.1
    var comboMax: Double = 5.0
    var comboWindow: TimeInterval = 1.5
    private var lastKillTime: TimeInterval = 0

    func addScore(base: Int, now: TimeInterval) {
        if now - lastKillTime <= comboWindow {
            combo = min(combo + comboIncrement, comboMax)
        } else {
            let idle = now - lastKillTime
            combo = max(1.0, combo - comboDecayPerSecond * idle)
        }
        lastKillTime = now
        score += Int(Double(base) * combo)
        bestScore = max(bestScore, score)
    }
}


