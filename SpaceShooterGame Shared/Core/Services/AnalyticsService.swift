import Foundation
import os

enum AnalyticsEvent: String {
    case runStart = "run_start"
    case runEnd = "run_end"
    case levelUp = "level_up"
    case powerupPick = "powerup_pick"
    case bossStart = "boss_start"
    case bossDefeat = "boss_defeat"
    case settingsChange = "settings_change"
    case iapPurchase = "iap_purchase"
}

final class AnalyticsService {
    static let shared = AnalyticsService()
    private let logger = Logger(subsystem: "com.spaceshooter.game", category: "analytics")

    func log(_ event: AnalyticsEvent, properties: [String: Any] = [:]) {
        let json = (try? JSONSerialization.data(withJSONObject: properties, options: []))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        logger.log("\(event.rawValue, privacy: .public) :: \(json, privacy: .public)")
    }
}


