import SpriteKit

final class CollisionSystem: NSObject, SKPhysicsContactDelegate {
    weak var scene: GameScene?

    init(scene: GameScene) { self.scene = scene }

    func didBegin(_ contact: SKPhysicsContact) {
        guard let a = contact.bodyA.node, let b = contact.bodyB.node else { return }
        let mask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        switch mask {
        case PhysicsCategory.playerBullet | PhysicsCategory.enemy:
            let enemyNode = (contact.bodyA.categoryBitMask == PhysicsCategory.enemy) ? a : b
            let bullet = (enemyNode === a) ? b : a
            bullet.removeFromParent()
            if let e = enemyNode as? EnemyNode {
                e.hp -= 1
                if e.hp <= 0 { e.removeFromParent(); scene?.addScore(1) }
            } else {
                enemyNode.removeFromParent()
                scene?.addScore(1)
            }
        case PhysicsCategory.player | PhysicsCategory.enemy:
            let enemyNode = (contact.bodyA.categoryBitMask == PhysicsCategory.enemy) ? a : b
            enemyNode.removeFromParent()
            scene?.playerHit()
        case PhysicsCategory.player | PhysicsCategory.enemyBullet:
            let bullet = (contact.bodyA.categoryBitMask == PhysicsCategory.enemyBullet) ? a : b
            bullet.removeFromParent()
            scene?.playerHit()
        case PhysicsCategory.player | PhysicsCategory.powerUp:
            let powerUp = (contact.bodyA.categoryBitMask == PhysicsCategory.powerUp) ? a : b
            powerUp.removeFromParent()
            // Check power-up type based on name
            if let name = powerUp.name {
                if name == "DEBUG_AID" {
                    scene?.collectAid()
                } else if name == "DEBUG_BULLETS" {
                    scene?.collectBulletsPowerUp()
                } else if name.hasPrefix("DEBUG_POWERUP_") {
                    let powerUpType = name.replacingOccurrences(of: "DEBUG_POWERUP_", with: "")
                    if let type = PowerUpType(rawValue: powerUpType) {
                        scene?.collectPowerUp(type)
                    }
                }
            }
        case PhysicsCategory.player | PhysicsCategory.pickup:
            let pickup = (contact.bodyA.categoryBitMask == PhysicsCategory.pickup) ? a : b
            pickup.removeFromParent()
            // Check if it's a coin
            if let name = pickup.name, name.hasPrefix("DEBUG_COIN_") {
                let coinValue = Int(name.components(separatedBy: "_").last ?? "1") ?? 1
                scene?.collectCoin(coinValue)
            }
        default:
            break
        }
    }
}


