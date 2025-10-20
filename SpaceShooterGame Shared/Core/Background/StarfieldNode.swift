import SpriteKit
#if canImport(UIKit)
import UIKit
#endif

final class StarfieldNode: SKNode {
    private struct Layer { let speed: CGFloat; let nodes: [SKSpriteNode] }
    private var layers: [Layer] = []
    private var sceneSize: CGSize
    private var nebulaNodes: [SKSpriteNode] = []

    init(size: CGSize, layersCount: Int = 5) {
        self.sceneSize = size
        super.init()
        createLayers(count: layersCount)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func layout(to size: CGSize) { sceneSize = size }

    func update(dt: TimeInterval) {
        // Scroll stars
        for layer in layers {
            for node in layer.nodes {
                node.position.y -= layer.speed * CGFloat(dt)
                if node.position.y <= -node.size.height { node.position.y += node.size.height * 2 }
            }
        }
        // Drift nebulas slowly (two stacked nodes for seamless scroll)
        for n in nebulaNodes {
            n.position.y -= 8 * CGFloat(dt)
            if n.position.y <= -n.size.height { n.position.y += n.size.height * 2 }
        }
    }

    private func createLayers(count: Int) {
        layers.removeAll()
        for i in 0..<count {
            let density = 0.8 + CGFloat(i) * 0.6
            let speed = 10 + CGFloat(i) * 16
            let texture = makeStarTexture(density: density, brightness: 0.8 + 0.1 * CGFloat(i))
            let n1 = SKSpriteNode(texture: texture)
            let n2 = SKSpriteNode(texture: texture)
            [n1, n2].forEach { n in n.anchorPoint = .zero; n.zPosition = -150 - CGFloat(i); addChild(n) }
            n1.position = .zero
            n2.position = CGPoint(x: 0, y: texture.size().height)
            layers.append(Layer(speed: speed, nodes: [n1, n2]))
        }
        // Add soft nebulas
        addNebulas()
    }

    private func makeStarTexture(density: CGFloat, brightness: CGFloat) -> SKTexture {
        #if canImport(UIKit)
        let size = sceneSize
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor.black.cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            let count = Int((size.width * size.height) / 10000 * density)
            for _ in 0..<count {
                let x = CGFloat.random(in: 0..<size.width)
                let y = CGFloat.random(in: 0..<size.height)
                let r = CGFloat.random(in: 0.3...1.0)
                let a = CGFloat.random(in: 0.4...1.0) * brightness
                cg.setFillColor(UIColor(white: 1.0, alpha: a).cgColor)
                cg.addEllipse(in: CGRect(x: x, y: y, width: r, height: r))
                cg.fillPath()
            }
        }
        return SKTexture(image: image)
        #else
        return SKTexture()
        #endif
    }

    private func addNebulas() {
        nebulaNodes.forEach { $0.removeFromParent() }
        nebulaNodes.removeAll()
        #if canImport(UIKit)
        let tex = makeNebulaTexture(size: sceneSize)
        let n1 = SKSpriteNode(texture: tex)
        let n2 = SKSpriteNode(texture: tex)
        [n1, n2].forEach { n in
            n.anchorPoint = .zero
            n.blendMode = .add
            n.alpha = 0.12
            n.zPosition = -140
            addChild(n)
        }
        n1.position = .zero
        n2.position = CGPoint(x: 0, y: tex.size().height)
        nebulaNodes.append(contentsOf: [n1, n2])
        #endif
    }

    private func makeNebulaTexture(size: CGSize) -> SKTexture {
        #if canImport(UIKit)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor.clear.cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            let blobs = Int.random(in: 3...5)
            for _ in 0..<blobs {
                let c = CGPoint(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: 0...size.height))
                let radius = CGFloat.random(in: size.width * 0.12...size.width * 0.28)
                let rect = CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)
                let color = UIColor(red: CGFloat.random(in: 0.25...0.45), green: CGFloat.random(in: 0.08...0.18), blue: CGFloat.random(in: 0.55...0.85), alpha: 1).cgColor
                cg.setFillColor(color)
                cg.setShadow(offset: .zero, blur: radius * 1.0, color: color)
                cg.addEllipse(in: rect)
                cg.fillPath()
            }
        }
        return SKTexture(image: image)
        #else
        return SKTexture()
        #endif
    }
}

