import Foundation

final class LevelSystem {
    private(set) var level: Int = 1
    var levelUpScore: Int = 20000
    var wavesPerLevel: Int = 3
    private var nextScoreThreshold: Int = 20000
    private var wavesSinceLevel: Int = 0

    func onWaveCompleted() -> Bool {
        wavesSinceLevel += 1
        if wavesSinceLevel >= wavesPerLevel { level += 1; wavesSinceLevel = 0; return true }
        return false
    }

    func onScoreChanged(_ score: Int) -> Bool {
        if score >= nextScoreThreshold {
            level += 1
            nextScoreThreshold += levelUpScore
            wavesSinceLevel = 0
            return true
        }
        return false
    }
}


