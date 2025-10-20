//
//  GameScene.swift
//  SpaceShooterGame Shared
//
//  Created by Keren Lint on 20/10/2025.
//

import SpriteKit
#if canImport(UIKit)
import UIKit
#endif

class GameScene: SKScene {
    private var player: PlayerShipNode?
    private var starfield: StarfieldNode?
    private var collisionSystem: CollisionSystem?
    private var score: Int = 0
    private let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var lives: Int = 3
    private let livesLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var isGameOver: Bool = false
    private let gameOverLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let restartTextLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let restartIconLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let restartButton = SKSpriteNode(color: .clear, size: .zero)
    private var level: Int = 1
    private let levelLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var spawnTimer: TimeInterval = 0
    private var spawnInterval: TimeInterval = 1.5

    // Input
    private var activeTouch: UITouch?
    private var touchOffset: CGPoint = .zero
    private let longPressKey = "longPressStart"
    private let longPressDuration: TimeInterval = 0.4

    override func didMove(to view: SKView) {
        backgroundColor = SKColor.black
        physicsWorld.gravity = .zero
        let cs = CollisionSystem(scene: self)
        physicsWorld.contactDelegate = cs
        collisionSystem = cs

        let sf = StarfieldNode(size: size, layersCount: 4)
        addChild(sf)
        starfield = sf

        let base = min(size.width, size.height)
        let shipPixelSize = CGSize(width: base * 0.18, height: base * 0.24)
        let ship = PlayerShipNode(pixelSize: shipPixelSize)
        ship.position = CGPoint(x: size.width * 0.5, y: size.height * 0.18)
        ship.zPosition = 10
        addChild(ship)
        ship.configureSystems(in: self)
        player = ship

        // Score label
        scoreLabel.fontSize = 24
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .top
        let topSafe = view.safeAreaInsets.top
        scoreLabel.position = CGPoint(x: 12, y: size.height - (topSafe + 20))
        scoreLabel.text = "Score: 0"
        scoreLabel.fontColor = .white
        addChild(scoreLabel)
        addLabelShadow(scoreLabel)

        livesLabel.fontSize = 22
        livesLabel.horizontalAlignmentMode = .right
        livesLabel.verticalAlignmentMode = .top
        livesLabel.position = CGPoint(x: size.width - 12, y: size.height - (topSafe + 20))
        livesLabel.text = "♥︎ x3"
        livesLabel.fontColor = .white
        addChild(livesLabel)
        addLabelShadow(livesLabel)

        // Game over label (hidden initially)
        gameOverLabel.fontSize = 28
        gameOverLabel.horizontalAlignmentMode = .center
        gameOverLabel.verticalAlignmentMode = .center
        gameOverLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        gameOverLabel.text = "Game Over"
        gameOverLabel.isHidden = true
        addChild(gameOverLabel)

        // Restart button (hidden initially): icon + text
        restartTextLabel.fontSize = 22
        restartTextLabel.horizontalAlignmentMode = .center
        restartTextLabel.verticalAlignmentMode = .center
        restartTextLabel.text = "Try Again"
        restartTextLabel.fontColor = .white

        // (icon removed)

        restartButton.isHidden = true
        restartButton.zPosition = gameOverLabel.zPosition
        restartButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5 - 40)
        addChild(restartButton)
        restartButton.addChild(restartTextLabel)
        layoutRestartButton()

        // Level label (top center)
        levelLabel.fontSize = 20
        levelLabel.horizontalAlignmentMode = .center
        levelLabel.verticalAlignmentMode = .top
        levelLabel.position = CGPoint(x: size.width * 0.5, y: size.height - (topSafe + 20))
        levelLabel.text = "Lv 1"
        addChild(levelLabel)

        spawnTimer = spawnInterval

        // Spawn a few simple enemies to test
        run(.repeatForever(.sequence([
            .wait(forDuration: 1.5),
            .run { [weak self] in self?.spawnRandomEnemy() }
        ])))
    }

    private var lastUpdateTime: TimeInterval = 0
    override func update(_ currentTime: TimeInterval) {
        if isGameOver { return }
        let dt = lastUpdateTime == 0 ? 1.0/60.0 : currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        starfield?.update(dt: dt)
        // spawning
        spawnTimer -= dt
        if spawnTimer <= 0 {
            spawnRandomEnemy()
            spawnTimer = spawnInterval
        }
    }

    // MARK: - Input handling (drag + long-press to shoot)
    #if os(iOS) || os(tvOS)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver {
            guard let t = touches.first else { return }
            let p = t.location(in: self)
            if restartButton.contains(p) { restartGame() }
            return
        }
        guard let player = player else { return }
        for touch in touches where activeTouch == nil {
            let location = touch.location(in: self)
            if player.contains(location) {
                activeTouch = touch
                touchOffset = CGPoint(x: player.position.x - location.x, y: player.position.y - location.y)
                player.removeAction(forKey: longPressKey)
                let start = SKAction.run { [weak self, weak touch] in
                    guard let self = self, let touch = touch else { return }
                    if self.activeTouch === touch {
                        self.player?.startAutoFire()
                    }
                }
                let seq = SKAction.sequence([SKAction.wait(forDuration: longPressDuration), start])
                player.run(seq, withKey: longPressKey)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver { return }
        guard let activeTouch = activeTouch, let player = player else { return }
        if touches.contains(activeTouch) {
            let location = activeTouch.location(in: self)
            var newPos = CGPoint(x: location.x + touchOffset.x, y: location.y + touchOffset.y)
            let rect = CGRect(x: player.sprite.size.width * 0.5, y: player.sprite.size.height * 0.5, width: size.width - player.sprite.size.width, height: size.height - player.sprite.size.height)
            newPos = clamp(point: newPos, to: rect)
            player.position = newPos
            player.setBankTilt(xVelocity: activeTouch.location(in: self).x - activeTouch.previousLocation(in: self).x)
            // Thruster intensity based on movement speed
            let dx = abs(activeTouch.location(in: self).x - activeTouch.previousLocation(in: self).x)
            let dy = abs(activeTouch.location(in: self).y - activeTouch.previousLocation(in: self).y)
            let speed = sqrt(dx*dx + dy*dy)
            player.setThrusterIntensity(min(1.0, speed / 12.0))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { endTouchesIfNeeded(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { endTouchesIfNeeded(touches) }

    private func endTouchesIfNeeded(_ touches: Set<UITouch>) {
        guard let activeTouch = activeTouch, let player = player else { return }
        if touches.contains(activeTouch) {
            self.activeTouch = nil
            player.removeAction(forKey: longPressKey)
            player.stopAutoFire()
        }
    }
    #endif

    // MARK: - Utilities
    private func clamp(point: CGPoint, to rect: CGRect) -> CGPoint {
        return CGPoint(
            x: max(rect.minX, min(rect.maxX, point.x)),
            y: max(rect.minY, min(rect.maxY, point.y))
        )
    }

    private func addLabelShadow(_ label: SKLabelNode) {
        let shadow = SKLabelNode(fontNamed: label.fontName)
        shadow.text = label.text
        shadow.fontSize = label.fontSize
        shadow.fontColor = SKColor(white: 0, alpha: 0.6)
        shadow.position = CGPoint(x: 2, y: -2)
        shadow.zPosition = -1
        label.addChild(shadow)
    }

    private func layoutRestartButton() {
        // Center text as the whole button
        let textWidth = restartTextLabel.frame.width
        restartTextLabel.position = .zero
        let height = restartTextLabel.frame.height + 12
        restartButton.size = CGSize(width: textWidth + 24, height: height)
    }
}

// MARK: - Minimal enemy spawning
extension GameScene {
    private func spawnRandomEnemy() {
        let scale: CGFloat = CGFloat.random(in: 1.2...2.0)
        let size = CGSize(width: 28 * scale, height: 22 * scale)
        // Use image set names (group path is not part of the name)
        let names = ["enemy1", "enemy2"]
        let chosen = names.randomElement()!
        let warm = SKColor(red: CGFloat.random(in: 0.7...1.0), green: CGFloat.random(in: 0.2...0.5), blue: CGFloat.random(in: 0.1...0.3), alpha: 1)
        let enemy = EnemyNode(size: size, color: warm, hp: 1, speed: 180, scoreValue: 1, textureName: chosen)
        let margin: CGFloat = 20
        let x = CGFloat.random(in: margin...(self.size.width - margin))
        enemy.position = CGPoint(x: x, y: self.size.height + size.height)
        addChild(enemy)
        let travel = self.size.height + size.height * 2
        let duration = TimeInterval(travel / max(60, enemy.moveSpeed))
        // Rotate enemy1 towards player if applicable
        if chosen.lowercased().contains("enemy1"), let player = player {
            let dx = player.position.x - enemy.position.x
            let dy = player.position.y - enemy.position.y
            enemy.zRotation = atan2(dy, dx) - .pi / 2
        }
        enemy.run(.sequence([.moveBy(x: 0, y: -travel, duration: duration), .removeFromParent()]))
    }

    // MARK: - Scoring
    func addScore(_ amount: Int) {
        score += amount
        scoreLabel.text = "Score: \(score)"
        let newLevel = max(1, score / 1000 + 1)
        if newLevel != level {
            level = newLevel
            levelLabel.text = "Lv \(level)"
            spawnInterval = max(0.6, 1.5 - Double(level - 1) * 0.1)
            levelLabel.run(.sequence([.scale(to: 1.2, duration: 0.08), .scale(to: 1.0, duration: 0.12)]))
        }
    }

    // MARK: - Player damage
    func playerHit() {
        guard lives > 0 else { return }
        lives -= 1
        livesLabel.text = "♥︎ x\(lives)"
        player?.showDamageFlash()
        if lives <= 0 { gameOver() }
    }

    private func gameOver() {
        isGameOver = true
        // Stop player actions and scene spawns
        removeAllActions()
        player?.removeAllActions()
        gameOverLabel.isHidden = false
        restartButton.isHidden = false
    }

    private func restartGame() {
        isGameOver = false
        score = 0
        lives = 3
        level = 1
        scoreLabel.text = "Score: 0"
        livesLabel.text = "♥︎ x3"
        levelLabel.text = "Lv 1"
        gameOverLabel.isHidden = true
        restartButton.isHidden = true
        lastUpdateTime = 0
        spawnInterval = 1.5
        spawnTimer = spawnInterval
        // Remove enemies
        enumerateChildNodes(withName: "//*") { node, _ in
            if node.physicsBody?.categoryBitMask == PhysicsCategory.enemy { node.removeFromParent() }
        }
    }
}

