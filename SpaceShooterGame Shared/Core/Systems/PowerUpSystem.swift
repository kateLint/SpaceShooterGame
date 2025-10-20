import SpriteKit

enum PowerUpID: String {
    case spread
    case missile
    case shield
    case magnet
    case scoreDoubler
    case timeWarp
}

final class PowerUpSystem {
    weak var scene: SKScene?
    weak var player: PlayerShipNode?

    private var activeTimers: [PowerUpID: TimeInterval] = [:]

    init(scene: SKScene, player: PlayerShipNode) {
        self.scene = scene
        self.player = player
    }

    func apply(_ id: PowerUpID, duration: TimeInterval) {
        activeTimers[id] = CACurrentMediaTime() + duration
        switch id {
        case .spread:
            // simple: raise fire rate
            player?.weaponSystem?.setFireRate(perSecond: 10)
        case .missile:
            // TODO: missile system later; placeholder raises fire rate slightly
            player?.weaponSystem?.setFireRate(perSecond: 8)
        case .shield:
            player?.healthSystem?.addShield()
        case .magnet:
            // handled in pickup system later
            break
        case .scoreDoubler:
            // handled by scoring multiplier later
            break
        case .timeWarp:
            scene?.speed = 0.75
        }
    }

    func update(now: TimeInterval) {
        for (id, end) in activeTimers {
            if now >= end { deactivate(id) }
        }
    }

    private func deactivate(_ id: PowerUpID) {
        activeTimers.removeValue(forKey: id)
        switch id {
        case .spread, .missile:
            player?.weaponSystem?.setFireRate(perSecond: 6)
        case .shield:
            // consumed on hit
            break
        case .magnet:
            break
        case .scoreDoubler:
            break
        case .timeWarp:
            scene?.speed = 1.0
        }
    }
}


