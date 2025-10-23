import SpriteKit
#if canImport(UIKit)
import UIKit
#endif

final class EnemyNode: SKNode {
    enum Kind { case ship, rocket, asteroid }
    let sprite: SKSpriteNode
    var hp: Int
    var moveSpeed: CGFloat
    var scoreValue: Int
    let kind: Kind
    private var eliteGlow: SKShapeNode?

    init(size: CGSize, color: SKColor, hp: Int, speed: CGFloat, scoreValue: Int, textureName: String? = nil, isElite: Bool = false) {
        #if canImport(UIKit)
        var texture: SKTexture
        if let name = textureName, !name.isEmpty {
            // Use asset from Assets.xcassets if present
            texture = SKTexture(imageNamed: name)
            // Infer kind from name
            if name.lowercased().contains("asteroid") { kind = .asteroid }
            else if name.lowercased().contains("rocket") { kind = .rocket }
            else { kind = .ship }
        } else {
            let styleRoll = Int.random(in: 0...2)
            if styleRoll == 0 {
                kind = .ship
                texture = EnemyNode.createWarmShipTexture(size: size, base: color)
            } else if styleRoll == 1 {
                kind = .rocket
                texture = EnemyNode.createRocketTexture(size: size, base: color)
            } else {
                kind = .asteroid
                texture = EnemyNode.createAsteroidTexture(size: size)
            }
        }
        #else
        kind = .ship
        let texture = SKTexture()
        #endif
        self.sprite = SKSpriteNode(texture: texture)
        self.hp = hp
        self.moveSpeed = speed * 0.85
        self.scoreValue = scoreValue
        super.init()
        sprite.zPosition = 6
        addChild(sprite)
        // Preserve texture aspect ratio when using asset textures
        #if canImport(UIKit)
        if textureName != nil {
            let texSize = texture.size()
            let scaleFactor = min(size.width / max(texSize.width, 1), size.height / max(texSize.height, 1))
            sprite.setScale(scaleFactor)
        } else {
            sprite.size = size
        }
        #else
        sprite.size = size
        #endif
        let body = SKPhysicsBody(texture: sprite.texture ?? SKTexture(), size: sprite.size)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.enemy
        // Do not physically collide (push) with anything, including other enemies
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.playerBullet | PhysicsCategory.player
        body.restitution = 0
        body.friction = 0
        body.linearDamping = 0
        body.angularDamping = 0
        body.allowsRotation = false
        self.physicsBody = body

        // Elite visual accent: glow ring
        if isElite {
            let r = max(sprite.size.width, sprite.size.height) * 0.6
            let ring = SKShapeNode(circleOfRadius: r)
            ring.fillColor = .clear
            ring.strokeColor = SKColor(red: 0.7, green: 0.3, blue: 1.0, alpha: 0.8)
            ring.lineWidth = 3
            ring.glowWidth = 8
            ring.zPosition = sprite.zPosition - 1
            addChild(ring)
            eliteGlow = ring
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

#if canImport(UIKit)
private extension EnemyNode {
    static func createWarmShipTexture(size: CGSize, base: SKColor) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)

            let warmBase = base.withAlphaComponent(1.0).cgColor
            let warmDark = UIColor(red: 0.45, green: 0.12, blue: 0.08, alpha: 1).cgColor
            let warmLight = UIColor(red: 0.98, green: 0.52, blue: 0.22, alpha: 1).cgColor
            let glow = UIColor(red: 1.0, green: 0.7, blue: 0.2, alpha: 0.8).cgColor

            let w = size.width
            let h = size.height
            let bodyW = w * 0.6
            let b = bodyW * 0.5

            // Wings (small curved fins)
            let wingY = -h * 0.05
            let wingDepth = h * 0.28
            let wingSpan = w * 0.9
            let wing = CGMutablePath()
            wing.move(to: CGPoint(x: b, y: wingY))
            wing.addQuadCurve(to: CGPoint(x: wingSpan * 0.45, y: wingY - wingDepth * 0.55), control: CGPoint(x: wingSpan * 0.55, y: wingY - wingDepth * 0.1))
            wing.addLine(to: CGPoint(x: b * 0.9, y: wingY - wingDepth * 0.5))
            wing.closeSubpath()
            cg.addPath(wing); cg.setFillColor(warmBase); cg.fillPath()
            cg.saveGState(); cg.scaleBy(x: -1, y: 1); cg.addPath(wing); cg.setFillColor(warmBase); cg.fillPath(); cg.restoreGState()

            // Body (triangular spearhead)
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 0, y: h * 0.5))
            body.addQuadCurve(to: CGPoint(x: b, y: h * 0.1), control: CGPoint(x: b * 1.2, y: h * 0.36))
            body.addQuadCurve(to: CGPoint(x: 0, y: -h * 0.46), control: CGPoint(x: b * 0.9, y: -h * 0.22))
            body.addQuadCurve(to: CGPoint(x: -b, y: h * 0.1), control: CGPoint(x: -b * 0.9, y: -h * 0.22))
            body.addQuadCurve(to: CGPoint(x: 0, y: h * 0.5), control: CGPoint(x: -b * 1.2, y: h * 0.36))
            body.closeSubpath()
            cg.addPath(body); cg.setFillColor(warmBase); cg.fillPath()

            // Edge rim (light)
            cg.addPath(body)
            cg.setStrokeColor(warmLight)
            cg.setLineWidth(h * 0.06)
            cg.strokePath()

            // Engine glow dot
            let r: CGFloat = min(w, h) * 0.08
            cg.setFillColor(glow)
            cg.addEllipse(in: CGRect(x: -r * 0.5, y: -h * 0.42 - r * 0.5, width: r, height: r))
            cg.fillPath()

            // Cockpit
            let canopy = CGRect(x: -b * 0.35, y: h * 0.12, width: bodyW * 0.7, height: h * 0.22)
            cg.setFillColor(UIColor(white: 1.0, alpha: 0.35).cgColor)
            cg.addPath(UIBezierPath(roundedRect: canopy, cornerRadius: canopy.height * 0.6).cgPath)
            cg.fillPath()
        }
        return SKTexture(image: image)
    }

    static func createRocketTexture(size: CGSize, base: SKColor) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)

            let bodyColor = base.cgColor
            let tipColor = UIColor(white: 1.0, alpha: 0.9).cgColor
            let finColor = UIColor(red: 0.9, green: 0.4, blue: 0.2, alpha: 1).cgColor

            let w = size.width
            let h = size.height

            // Body capsule
            let bodyRect = CGRect(x: -w * 0.2, y: -h * 0.4, width: w * 0.4, height: h * 0.8)
            let bodyPath = UIBezierPath(roundedRect: bodyRect, cornerRadius: w * 0.2).cgPath
            cg.addPath(bodyPath)
            cg.setFillColor(bodyColor)
            cg.fillPath()

            // Nose cone
            let cone = CGMutablePath()
            cone.move(to: CGPoint(x: -w * 0.2, y: h * 0.4))
            cone.addLine(to: CGPoint(x: 0, y: h * 0.55))
            cone.addLine(to: CGPoint(x: w * 0.2, y: h * 0.4))
            cone.closeSubpath()
            cg.addPath(cone)
            cg.setFillColor(tipColor)
            cg.fillPath()

            // Fins
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: -w * 0.2, y: -h * 0.25))
            fin.addLine(to: CGPoint(x: -w * 0.45, y: -h * 0.45))
            fin.addLine(to: CGPoint(x: -w * 0.2, y: -h * 0.4))
            fin.closeSubpath()
            cg.addPath(fin); cg.setFillColor(finColor); cg.fillPath()
            cg.saveGState(); cg.scaleBy(x: -1, y: 1); cg.addPath(fin); cg.setFillColor(finColor); cg.fillPath(); cg.restoreGState()

            // Window
            let r: CGFloat = min(w, h) * 0.12
            cg.setFillColor(UIColor(white: 1.0, alpha: 0.5).cgColor)
            cg.addEllipse(in: CGRect(x: -r * 0.5, y: h * 0.05, width: r, height: r))
            cg.fillPath()
        }
        return SKTexture(image: image)
    }

    static func createAsteroidTexture(size: CGSize) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)

            let w = size.width, h = size.height
            let radius = min(w, h) * 0.5
            // Build a rough rock outline
            let steps = 10
            let path = CGMutablePath()
            for i in 0..<steps {
                let t = CGFloat(i) / CGFloat(steps) * 2 * .pi
                let r = radius * (0.75 + CGFloat.random(in: 0...0.25))
                let p = CGPoint(x: cos(t) * r, y: sin(t) * r)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
            // Fill with rock gradient
            let dark = UIColor(white: 0.22, alpha: 1).cgColor
            let mid = UIColor(white: 0.35, alpha: 1).cgColor
            let light = UIColor(white: 0.75, alpha: 1).cgColor
            let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [light, mid, dark] as CFArray, locations: [0, 0.4, 1])!
            cg.saveGState(); cg.addPath(path); cg.clip();
            cg.drawRadialGradient(grad, startCenter: CGPoint.zero, startRadius: 0, endCenter: CGPoint(x: -radius * 0.2, y: -radius * 0.2), endRadius: radius * 1.1, options: [])
            cg.restoreGState()
            // Craters
            cg.setFillColor(UIColor(white: 0.1, alpha: 0.25).cgColor)
            let craterCount = 4
            for _ in 0..<craterCount {
                let cr = CGFloat.random(in: radius * 0.1...radius * 0.22)
                let cx = CGFloat.random(in: -radius * 0.4...radius * 0.4)
                let cy = CGFloat.random(in: -radius * 0.4...radius * 0.4)
                cg.addEllipse(in: CGRect(x: cx - cr, y: cy - cr, width: cr * 2, height: cr * 2))
                cg.fillPath()
            }
        }
        return SKTexture(image: image)
    }
}
#endif


