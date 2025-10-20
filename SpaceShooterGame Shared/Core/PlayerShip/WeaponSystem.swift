import SpriteKit

final class WeaponSystem {
    weak var scene: SKScene?
    weak var owner: PlayerShipNode?

    private var fireRatePerSecond: CGFloat = 6.0 // configurable later
    private let actionKey = "weapon.autofire"

    init(scene: SKScene, owner: PlayerShipNode) {
        self.scene = scene
        self.owner = owner
    }

    func startAutoFire() {
        guard let owner = owner, owner.action(forKey: actionKey) == nil else { return }
        let fire = SKAction.run { [weak self] in self?.fireBullet() }
        let wait = SKAction.wait(forDuration: TimeInterval(1.0 / max(1.0, fireRatePerSecond)))
        owner.run(.repeatForever(.sequence([fire, wait])), withKey: actionKey)
    }

    func stopAutoFire() {
        owner?.removeAction(forKey: actionKey)
    }

    func setFireRate(perSecond: CGFloat) {
        fireRatePerSecond = max(1.0, perSecond)
        // restarting sequence ensures new rate is applied
        if owner?.action(forKey: actionKey) != nil {
            stopAutoFire(); startAutoFire()
        }
    }

    private func fireBullet() {
        guard let scene = scene, let owner = owner else { return }
        let radius = max(2.0, min(scene.size.width, scene.size.height) * 0.006)
        let bullet = SKShapeNode(circleOfRadius: radius)
        bullet.fillColor = .white
        bullet.strokeColor = SKColor(white: 0.85, alpha: 1.0)
        bullet.glowWidth = radius * 0.8
        bullet.zPosition = 20
        bullet.name = "playerBullet"

        // physics
        let body = SKPhysicsBody(circleOfRadius: radius)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.enemy
        bullet.physicsBody = body

        bullet.position = CGPoint(x: owner.position.x, y: owner.position.y + owner.sprite.size.height * 0.45)
        scene.addChild(bullet)

        let travel = scene.size.height - bullet.position.y + 24
        let duration = TimeInterval(travel / max(350, scene.size.height * 0.9))
        bullet.run(.sequence([.moveBy(x: 0, y: travel, duration: duration), .removeFromParent()]))
    }
}


