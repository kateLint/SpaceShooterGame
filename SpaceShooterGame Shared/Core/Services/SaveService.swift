import Foundation

struct SaveSettings: Codable {
    var music: Float = 0.7
    var sfx: Float = 0.9
    var haptics: Bool = true
    var controlMode: String = "drag"
    var colorblindMode: String = "none"
}

struct SaveData: Codable {
    var bestScore: Int = 0
    var coins: Int = 0
    var settings: SaveSettings = SaveSettings()
    var cosmetics: [String: [String]] = ["ownedSkins": ["default"], "equippedSkin": ["default"]]
}

final class SaveService {
    static let shared = SaveService()
    private init() {}

    private let defaults = UserDefaults.standard
    private let key = "SpaceShooter.SaveData.v1"

    func load() -> SaveData {
        if let data = defaults.data(forKey: key), let decoded = try? JSONDecoder().decode(SaveData.self, from: data) {
            return decoded
        }
        return SaveData()
    }

    func save(_ save: SaveData) {
        if let data = try? JSONEncoder().encode(save) {
            defaults.set(data, forKey: key)
            defaults.synchronize()
        }
    }

    func updateBestScore(_ score: Int) {
        var s = load()
        if score > s.bestScore { s.bestScore = score; save(s) }
    }
}


