import SpriteKit

final class PauseOverlay: SKNode {
    private let background = SKSpriteNode(color: SKColor(white: 0, alpha: 0.6), size: .zero)
    private let label = SKLabelNode(fontNamed: "AvenirNext-Bold")

    override init() {
        super.init()
        addChild(background)
        label.text = "Paused"
        label.fontSize = 28
        label.position = .zero
        addChild(label)
        isHidden = true
        zPosition = 1000
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func layout(in size: CGSize) {
        background.size = size
        background.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        label.position = background.position
    }
}


