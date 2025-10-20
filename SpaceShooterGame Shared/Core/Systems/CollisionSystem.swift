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
            enemyNode.removeFromParent()
            scene?.addScore(1)
        case PhysicsCategory.player | PhysicsCategory.enemy:
            let enemyNode = (contact.bodyA.categoryBitMask == PhysicsCategory.enemy) ? a : b
            enemyNode.removeFromParent()
            scene?.playerHit()
        default:
            break
        }
    }
}


