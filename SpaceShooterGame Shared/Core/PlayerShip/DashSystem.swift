import SpriteKit

final class DashSystem {
    var cooldown: TimeInterval = 4.0
    var iFrames: TimeInterval = 0.3
    private var lastDashTime: TimeInterval = -100

    func tryDash(now: TimeInterval, node: SKNode, distance: CGFloat = 160) -> Bool {
        guard now - lastDashTime >= cooldown else { return false }
        lastDashTime = now
        // simple forward dash upwards
        let dash = SKAction.moveBy(x: 0, y: distance, duration: 0.12)
        dash.timingMode = .easeOut
        node.run(dash)
        // caller should apply invulnerability for iFrames
        return true
    }
}


