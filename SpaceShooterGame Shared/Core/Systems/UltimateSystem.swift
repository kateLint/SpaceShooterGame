import SpriteKit

final class UltimateSystem {
    private(set) var charge: CGFloat = 0
    var maxCharge: CGFloat = 100
    var isActive: Bool = false

    func gain(_ value: CGFloat) { charge = min(maxCharge, charge + max(0, value)) }
    func reset() { charge = 0 }

    func canActivate() -> Bool { !isActive && charge >= maxCharge }

    func activate(in scene: SKScene, from origin: CGPoint, duration: TimeInterval = 1.2) {
        guard canActivate() else { return }
        isActive = true
        charge = 0
        let width = max(10, scene.size.width * 0.12)
        let height = scene.size.height
        let beam = SKShapeNode(rectOf: CGSize(width: width, height: height))
        beam.fillColor = SKColor(red: 0.2, green: 0.8, blue: 1.0, alpha: 0.7)
        beam.strokeColor = .clear
        beam.zPosition = 30
        beam.position = CGPoint(x: origin.x, y: scene.size.height * 0.5)
        let body = SKPhysicsBody(rectangleOf: beam.frame.size)
        body.isDynamic = false
        body.categoryBitMask = PhysicsCategory.playerBullet
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.enemy
        beam.physicsBody = body
        scene.addChild(beam)
        let fade = SKAction.sequence([.fadeAlpha(to: 1.0, duration: 0.1), .wait(forDuration: duration - 0.2), .fadeOut(withDuration: 0.1)])
        beam.run(.sequence([fade, .removeFromParent(), .run { [weak self] in self?.isActive = false }]))
    }
}


