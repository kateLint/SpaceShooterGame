import SpriteKit
#if canImport(UIKit)
import UIKit
#endif

final class PlayerShipNode: SKNode {
    let sprite: SKSpriteNode
    private(set) var weaponSystem: WeaponSystem?
    private let thrusterLeft = SKShapeNode(circleOfRadius: 6)
    private let thrusterRight = SKShapeNode(circleOfRadius: 6)

    init(pixelSize: CGSize, assetName: String? = "Spaceship") {
        #if canImport(UIKit)
        var chosenTexture: SKTexture? = nil
        if let name = assetName {
            // Asset names are the image set names (no folder prefix)
            let candidates = [name, name.lowercased(), name.capitalized, "player", "player_ship"]
            for candidate in candidates {
                let img = UIImage(named: candidate)
                if let img = img {
                    chosenTexture = SKTexture(image: img)
                    break
                }
            }
        }
        let texture = chosenTexture ?? PlayerShipNode.createTexture(pixelSize: pixelSize)
        #else
        let texture = SKTexture()
        #endif
        self.sprite = SKSpriteNode(texture: texture)
        self.sprite.size = pixelSize
        super.init()
        self.sprite.zPosition = 10
        addChild(sprite)

        // Thruster glows (emissive)
        [thrusterLeft, thrusterRight].forEach { glow in
            glow.fillColor = SKColor(red: 0.16, green: 0.88, blue: 0.88, alpha: 0.9)
            glow.strokeColor = .clear
            glow.alpha = 0.6
            glow.glowWidth = 8
            glow.zPosition = 9
            glow.blendMode = .add
            addChild(glow)
        }
        layoutThrusters()

        // Basic physics body (capsule-like rectangle)
        let body = SKPhysicsBody(rectangleOf: sprite.size)
        body.isDynamic = true
        body.affectedByGravity = false
        body.mass = 1
        body.categoryBitMask = PhysicsCategory.player
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.enemy | PhysicsCategory.enemyBullet | PhysicsCategory.powerUp | PhysicsCategory.pickup
        body.usesPreciseCollisionDetection = true
        self.physicsBody = body
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configureSystems(in scene: SKScene) {
        let weapon = WeaponSystem(scene: scene, owner: self)
        self.weaponSystem = weapon
    }

    func startAutoFire() { weaponSystem?.startAutoFire() }
    func stopAutoFire() { weaponSystem?.stopAutoFire() }

    // Health handling removed for this minimal setup

    func setBankTilt(xVelocity: CGFloat) {
        // Quantize into 5 frames (-2,-1,0,1,2)
        let normalized = max(-1, min(1, xVelocity / 600.0))
        let bucket = Int(round(normalized * 2)) // -2...2
        let angleDeg = CGFloat(bucket) * 6.0
        sprite.run(.rotate(toAngle: angleDeg * .pi / 180.0, duration: 0.06), withKey: "bank")
    }

    func setThrusterIntensity(_ intensity: CGFloat) {
        let clamped = max(0.2, min(1.0, intensity))
        let baseScale: CGFloat = 1.0 + clamped * 0.8
        thrusterLeft.alpha = 0.4 + clamped * 0.6
        thrusterRight.alpha = thrusterLeft.alpha
        thrusterLeft.setScale(baseScale)
        thrusterRight.setScale(baseScale)
    }

    func showDamageFlash() {
        let overlay = SKSpriteNode(color: SKColor(red: 1, green: 0, blue: 0, alpha: 0.3), size: sprite.size)
        overlay.zPosition = 11
        overlay.alpha = 0.0
        addChild(overlay)
        overlay.run(.sequence([.fadeAlpha(to: 1.0, duration: 0.05), .fadeOut(withDuration: 0.12), .removeFromParent()]))
    }

    private func layoutThrusters() {
        let offsetY = -sprite.size.height * 0.38
        let offsetX = sprite.size.width * 0.16
        thrusterLeft.position = CGPoint(x: -offsetX, y: offsetY)
        thrusterRight.position = CGPoint(x: offsetX, y: offsetY)
    }

    #if canImport(UIKit)
    private static func createTexture(pixelSize: CGSize) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: pixelSize)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: pixelSize.width * 0.5, y: pixelSize.height * 0.5)
            cg.scaleBy(x: 1, y: -1)

            // Palette from brief
            let deepNavy = UIColor(red: 0x0B/255.0, green: 0x1E/255.0, blue: 0x3A/255.0, alpha: 1.0).cgColor // #0B1E3A
            let cyan = UIColor(red: 0x28/255.0, green: 0xE0/255.0, blue: 0xE0/255.0, alpha: 1.0).cgColor // #28E0E0
            let orange = UIColor(red: 0xF5/255.0, green: 0xA6/255.0, blue: 0x23/255.0, alpha: 1.0).cgColor // #F5A623

            let w = pixelSize.width, h = pixelSize.height
            let bodyWidth = w * 0.38
            let wingSpan = w * 1.05
            let wingDepth = h * 0.22
            let wingY = -h * 0.05

        // Wings (sleeker)
            let wing = CGMutablePath()
            wing.move(to: CGPoint(x: bodyWidth * 0.5, y: wingY))
        wing.addQuadCurve(to: CGPoint(x: wingSpan * 0.48, y: wingY - wingDepth * 0.35), control: CGPoint(x: wingSpan * 0.52, y: wingY - wingDepth * 0.1))
        wing.addQuadCurve(to: CGPoint(x: wingSpan * 0.32, y: wingY - wingDepth * 0.96), control: CGPoint(x: wingSpan * 0.44, y: wingY - wingDepth * 0.75))
        wing.addQuadCurve(to: CGPoint(x: bodyWidth * 0.5, y: wingY - wingDepth * 0.55), control: CGPoint(x: wingSpan * 0.28, y: wingY - wingDepth * 0.7))
            wing.closeSubpath()
            cg.addPath(wing)
            cg.setFillColor(deepNavy)
            cg.fillPath()
            cg.saveGState()
            cg.translateBy(x: 0, y: 0)
            cg.scaleBy(x: -1, y: 1)
            cg.addPath(wing)
            cg.setFillColor(deepNavy)
            cg.fillPath()
            cg.restoreGState()

            // Body
            let b = bodyWidth * 0.5
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 0, y: h * 0.5))
            body.addQuadCurve(to: CGPoint(x: b, y: h * 0.15), control: CGPoint(x: b * 1.2, y: h * 0.36))
            body.addLine(to: CGPoint(x: b * 0.85, y: -h * 0.46))
            body.addQuadCurve(to: CGPoint(x: -b * 0.85, y: -h * 0.46), control: CGPoint(x: 0, y: -h * 0.52))
            body.addLine(to: CGPoint(x: -b, y: h * 0.15))
            body.addQuadCurve(to: CGPoint(x: 0, y: h * 0.5), control: CGPoint(x: -b * 1.2, y: h * 0.36))
            body.closeSubpath()
            cg.addPath(body)
            cg.setFillColor(deepNavy)
            cg.fillPath()
            cg.addPath(body)
            // Emissive rim (cyan), thinner and crisp
            cg.setStrokeColor(cyan)
            cg.setLineWidth(h * 0.01)
            cg.strokePath()

            // Orange accents near wing roots (smaller)
            cg.setFillColor(orange)
            cg.addEllipse(in: CGRect(x: -b * 0.58, y: 0 - h * 0.02, width: h * 0.045, height: h * 0.045))
            cg.addEllipse(in: CGRect(x: b * 0.58 - h * 0.045, y: 0 - h * 0.02, width: h * 0.045, height: h * 0.045))
            cg.fillPath()

            // Canopy
            let canopyRect = CGRect(x: -b * 0.42, y: h * 0.17, width: bodyWidth * 0.84, height: h * 0.22)
            let canopy = UIBezierPath(roundedRect: canopyRect, cornerRadius: canopyRect.height * 0.6).cgPath
            cg.addPath(canopy)
            cg.setFillColor(cyan)
            cg.fillPath()
        }
        return SKTexture(image: image)
    }
    #endif
}


