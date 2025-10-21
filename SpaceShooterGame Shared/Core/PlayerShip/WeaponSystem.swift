import SpriteKit

final class WeaponSystem {
    weak var scene: SKScene?
    weak var owner: PlayerShipNode?

    private var fireRatePerSecond: CGFloat = 6.0 // configurable later
    private let actionKey = "weapon.autofire"
    private var weaponMode: WeaponMode = .single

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
    
    func setWeaponMode(_ mode: WeaponMode) {
        weaponMode = mode
    }
    
    func setDualFireguns(_ enabled: Bool) {
        // Legacy support - converts to new system
        weaponMode = enabled ? .x2 : .single
    }

    private func fireBullet() {
        guard let scene = scene, let owner = owner else { return }
        
        switch weaponMode {
        case .single:
            fireSingleBullet(at: CGPoint(x: owner.position.x, y: owner.position.y + owner.sprite.size.height * 0.45))
            
        case .x2:
            let offset: CGFloat = 15
            fireSingleBullet(at: CGPoint(x: owner.position.x - offset, y: owner.position.y + owner.sprite.size.height * 0.45))
            fireSingleBullet(at: CGPoint(x: owner.position.x + offset, y: owner.position.y + owner.sprite.size.height * 0.45))
            
        case .x3(let angle):
            let offset: CGFloat = 15
            let radians = angle * .pi / 180
            fireSingleBullet(at: CGPoint(x: owner.position.x, y: owner.position.y + owner.sprite.size.height * 0.45))
            fireSingleBullet(at: CGPoint(x: owner.position.x - offset, y: owner.position.y + owner.sprite.size.height * 0.45), angle: -radians)
            fireSingleBullet(at: CGPoint(x: owner.position.x + offset, y: owner.position.y + owner.sprite.size.height * 0.45), angle: radians)
            
        case .x4(let innerOffset, let outerOffset):
            let shipWidth: CGFloat = owner.sprite.size.width
            let halfWidth: CGFloat = shipWidth * 0.5
            // Ensure all spawn points are within the ship's bounds
            let maxInside: CGFloat = halfWidth * 0.9
            // Map provided offsets (in ship-width multiples) to safe in-ship offsets
            let mappedInner = min(shipWidth * innerOffset, halfWidth * 0.6)
            let mappedOuter = min(shipWidth * outerOffset, maxInside)
            let y = owner.position.y + owner.sprite.size.height * 0.45
            // Left pair (outer near edge, inner closer to center)
            fireSingleBullet(at: CGPoint(x: owner.position.x - mappedOuter, y: y))
            fireSingleBullet(at: CGPoint(x: owner.position.x - mappedInner, y: y))
            // Right pair
            fireSingleBullet(at: CGPoint(x: owner.position.x + mappedInner, y: y))
            fireSingleBullet(at: CGPoint(x: owner.position.x + mappedOuter, y: y))
        }
    }
    
    private func fireSingleBullet(at position: CGPoint, angle: CGFloat = 0) {
        guard let scene = scene else { return }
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

        bullet.position = position
        bullet.zRotation = angle
        scene.addChild(bullet)

        let travel = scene.size.height - bullet.position.y + 24
        let duration = TimeInterval(travel / max(350, scene.size.height * 0.9))
        let velocity = CGPoint(x: sin(angle) * travel, y: cos(angle) * travel)
        bullet.run(.sequence([.moveBy(x: velocity.x, y: velocity.y, duration: duration), .removeFromParent()]))
    }
}


