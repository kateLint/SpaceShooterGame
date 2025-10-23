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
    private let livesCountLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let livesContainer = SKNode()
    private let livesIcon = SKSpriteNode()
    private let hudContainer = SKNode()
    private var isGameOver: Bool = false
    // Deprecated legacy game over UI (replaced by popup) — removed
    private var level: Int = 1
    private let levelLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var spawnTimer: TimeInterval = 0
    private var spawnInterval: TimeInterval = 1.9
    private let maxEnemiesOnScreen = 8
    private var aidSpawnTimer: TimeInterval = 0
    private let aidSpawnCooldown: TimeInterval = 2.0
    // Legacy bullets power-up removed in favor of PowerUpManager weapon modes
    private var currentBackgroundLayer: SKSpriteNode?
    private var coins: Int = 0
    private let coinsLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var powerUpManager = PowerUpManager()
    private var maxPowerUpsOnScreen = 3

    // High Scores (Top 3)
    private let bestScoresKey = "SpaceShooterGame.bestScores.v1"
    private var bestScores: [Int] = []
    private let bestScoresTitleLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private var bestRankLabels: [SKLabelNode] = []
    private var bestValueLabels: [SKLabelNode] = []

    // Confetti
    private let confettiContainer = SKNode()

    // Game Over Popup UI
    private let gameOverPopup = SKNode()
    private let popupDim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.65), size: .zero)
    private let popupPanel = SKShapeNode()
    private let popupGlow = SKShapeNode()
    private let popupGradient = SKSpriteNode()
    private let popupTitleLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let popupFinalScoreLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
    private let popupScoreValueLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let playAgainButton = SKShapeNode()
    private let playAgainGlow = SKShapeNode()
    private let playAgainLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let starIcon = SKLabelNode(fontNamed: "AvenirNext-Bold")

    // Input
    private var activeTouch: UITouch?
    private var touchOffset: CGPoint = .zero
    private let longPressKey = "longPressStart"
    private let longPressDuration: TimeInterval = 0.4

    override func didMove(to view: SKView) {
        removeAllChildren()
        removeAllActions()
        currentBackgroundLayer = nil

        backgroundColor = SKColor.black
        physicsWorld.gravity = .zero
        let cs = CollisionSystem(scene: self)
        physicsWorld.contactDelegate = cs
        collisionSystem = cs

        let sf = StarfieldNode(size: size, layersCount: 4)
        addChild(sf)
        starfield = sf

        // Add first dynamic background so scene never shows empty black
        changeBackgroundForLevel(1)

        let base = min(size.width, size.height)
        let shipPixelSize = CGSize(width: base * 0.18, height: base * 0.24)
        let ship = PlayerShipNode(pixelSize: shipPixelSize)
        ship.position = CGPoint(x: size.width * 0.5, y: size.height * 0.18)
        ship.zPosition = 10
        addChild(ship)
        ship.configureSystems(in: self)
        player = ship

        // HUD container (isolates HUD from any scene transforms)
        hudContainer.zPosition = 1000
        addChild(hudContainer)

        // Preload best scores
        bestScores = loadBestScores()

        // Score label (no background panel)
        scoreLabel.fontSize = 24
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .top
        let topSafe = view.safeAreaInsets.top
        // Y pinned once; internal HUD elements won’t recompute this
        let hudTopY = round(size.height - (topSafe + 20))
        scoreLabel.position = CGPoint(x: 12, y: hudTopY)
        scoreLabel.text = "Score: 0"
        scoreLabel.fontColor = .white
        scoreLabel.name = "DEBUG_SCORE_LABEL"
        scoreLabel.removeAllChildren()
        hudContainer.addChild(scoreLabel)

        // Lives UI: icon + white count side-by-side (no background panel)
        hudContainer.addChild(livesContainer)

        // Lives icon: use red heart character for crisp rendering
        livesIcon.isHidden = true
        livesLabel.fontSize = 24
        livesLabel.horizontalAlignmentMode = .right
        livesLabel.verticalAlignmentMode = .top
        livesLabel.text = "❤️"
        livesLabel.fontColor = .white // emoji provides its own red color
        livesLabel.name = "DEBUG_LIVES_HEART"
        livesContainer.addChild(livesLabel)

        livesCountLabel.fontSize = 24
        livesCountLabel.horizontalAlignmentMode = .right
        livesCountLabel.verticalAlignmentMode = .top
        livesCountLabel.text = "x3"
        livesCountLabel.fontColor = .white
        livesCountLabel.name = "DEBUG_LIVES_COUNT"
        livesContainer.addChild(livesCountLabel)

        // Position lives container near top-right once; keep y pinned
        livesContainer.position = CGPoint(x: size.width - 12, y: hudTopY)
        // Layout icon + text inside the container
        layoutLivesUI()

        // Setup Game Over popup (hidden initially)
        setupGameOverPopup(in: view)

        // Level label (top center) - positioned lower to avoid Dynamic Island
        levelLabel.fontSize = 24
        levelLabel.horizontalAlignmentMode = .center
        levelLabel.verticalAlignmentMode = .top
        levelLabel.position = CGPoint(x: size.width * 0.5, y: size.height - (topSafe + 60))
        levelLabel.text = "Lv 1"
        levelLabel.fontColor = .white
        levelLabel.zPosition = 100
        levelLabel.name = "DEBUG_LEVEL_LABEL"
        levelLabel.removeAllChildren()
        addChild(levelLabel)
        // REMOVE shadow for level label to avoid duplicate text layer

        // Coins label (bottom left)
        coinsLabel.fontSize = 20
        coinsLabel.horizontalAlignmentMode = .left
        coinsLabel.verticalAlignmentMode = .bottom
        coinsLabel.position = CGPoint(x: 12, y: 20)
        coinsLabel.text = "Coins: 0"
        coinsLabel.fontColor = .yellow
        coinsLabel.name = "DEBUG_COINS_LABEL"
        coinsLabel.removeAllChildren()
        addChild(coinsLabel)

        spawnTimer = spawnInterval
    }

    private var lastUpdateTime: TimeInterval = 0
    override func update(_ currentTime: TimeInterval) {
        if isGameOver { return }
        let dt = lastUpdateTime == 0 ? 1.0/60.0 : currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        starfield?.update(dt: dt)
        
        cleanupDuplicateLabels()
        // spawning (limit enemies on screen to prevent lag)
        spawnTimer -= dt
        if spawnTimer <= 0 {
            let enemyCount = children.filter { $0.physicsBody?.categoryBitMask == PhysicsCategory.enemy }.count
            if enemyCount < maxEnemiesOnScreen {
                spawnRandomEnemy()
            }
            spawnTimer = spawnInterval
        }
        
        // Check for aid spawn condition
        aidSpawnTimer -= dt
        checkAidSpawnCondition()
        
        // Sync player weapon with PowerUpManager state
        if let _ = player?.weaponSystem {
            switch powerUpManager.currentMode {
            case .single: player?.weaponSystem?.setWeaponMode(.single)
            case .x2: player?.weaponSystem?.setWeaponMode(.x2)
            case .x3(let ang): player?.weaponSystem?.setWeaponMode(.x3(outerAngle: ang))
            case .x4(let inner, let outer): player?.weaponSystem?.setWeaponMode(.x4(innerOffset: inner, outerOffset: outer))
            }
        }
        
        // Spawn coins occasionally (reduced rate)
        if Int.random(in: 0...100) < 1 { // 1% chance per frame (reduced from 3%)
            spawnRandomCoin()
        }
        
        // Update power-up manager
        powerUpManager.update(deltaTime: dt, now: Date())
        
        // Spawn power-ups
        if powerUpManager.canSpawnPowerUp() {
            if let powerUpType = powerUpManager.selectPowerUpType() {
                spawnPowerUp(powerUpType)
            }
        }
    }

    // MARK: - Input handling (drag + long-press to shoot)
#if os(iOS) || os(tvOS)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver {
            guard let t = touches.first else { return }
            let p = t.location(in: gameOverPopup)
            if playAgainButton.contains(p) {
                playAgainButton.fillColor = SKColor(white: 1.0, alpha: 0.15)
                restartGame()
            }
            return
        }
        guard let player = player else { return }
        for touch in touches where activeTouch == nil {
            let location = touch.location(in: self)
            // Check if touch is on player or nearby (larger touch area)
            let touchRadius: CGFloat = 60
            let distance = hypot(location.x - player.position.x, location.y - player.position.y)
            if distance <= touchRadius {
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
            let rect = CGRect(x: player.sprite.size.width * 0.5, y: player.sprite.size.height * 0.5, width: size.width - player.sprite.size.width, height: size.height - player.sprite.size.height * 2)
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
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver {
            // The game restart is now handled in touchesBegan.
            // We just ensure the button returns to its normal state.
            playAgainButton.fillColor = SKColor(red: 0.1, green: 0.15, blue: 0.2, alpha: 0.9)
            return
        }
        endTouchesIfNeeded(touches)
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver {
            playAgainButton.fillColor = SKColor(white: 1.0, alpha: 0.08)
            return
        }
        endTouchesIfNeeded(touches)
    }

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

    // MARK: - Game Over Popup
    private func setupGameOverPopup(in view: SKView) {
        // Position popup container at center; all children use local coords
        gameOverPopup.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)

        // Dim background
        popupDim.size = size
        popupDim.position = .zero
        popupDim.zPosition = 1000
        popupDim.isHidden = true
        popupDim.name = "popupDim"
        popupDim.color = SKColor(red: 0.05, green: 0.05, blue: 0.15, alpha: 0.85)

        // Main panel setup
        let panelWidth = min(size.width * 0.85, 380)
        let panelHeight: CGFloat = 400
        let panelRect = CGRect(x: -panelWidth * 0.5, y: -panelHeight * 0.5, width: panelWidth, height: panelHeight)
        
        // Outer glow for the main panel
        popupGlow.path = CGPath(roundedRect: panelRect.insetBy(dx: -8, dy: -8), cornerWidth: 24, cornerHeight: 24, transform: nil)
        popupGlow.fillColor = .clear
        popupGlow.strokeColor = SKColor(red: 0.2, green: 0.4, blue: 1.0, alpha: 0.3)
        popupGlow.lineWidth = 4
        popupGlow.glowWidth = 12
        popupGlow.zPosition = 1000.5
        
        // Main panel node
        popupPanel.path = CGPath(roundedRect: panelRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
        popupPanel.fillColor = SKColor(red: 0.08, green: 0.12, blue: 0.25, alpha: 0.95)
        popupPanel.strokeColor = SKColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 0.6)
        popupPanel.lineWidth = 2
        popupPanel.zPosition = 1001

        // "Game Over" Title
        popupTitleLabel.text = "Game Over"
        popupTitleLabel.fontSize = 40
        popupTitleLabel.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.5, alpha: 1.0)
        popupTitleLabel.position = CGPoint(x: 0, y: panelHeight * 0.5 - 60)
        popupTitleLabel.zPosition = 1002
        popupTitleLabel.fontName = "AvenirNext-Heavy"

        // "Final Score" Label
        popupFinalScoreLabel.text = "Final Score :"
        popupFinalScoreLabel.fontSize = 18
        popupFinalScoreLabel.fontColor = SKColor(white: 0.8, alpha: 1)
        popupFinalScoreLabel.position = CGPoint(x: 0, y: panelHeight * 0.5 - 120)
        popupFinalScoreLabel.zPosition = 1002
        popupFinalScoreLabel.fontName = "AvenirNext-Medium"

        // Score Value
        popupScoreValueLabel.text = "0"
        popupScoreValueLabel.fontSize = 34
        popupScoreValueLabel.fontColor = SKColor(red: 1.0, green: 0.85, blue: 0.5, alpha: 1.0)
        popupScoreValueLabel.position = CGPoint(x: 0, y: panelHeight * 0.5 - 165)
        popupScoreValueLabel.zPosition = 1002
        popupScoreValueLabel.fontName = "AvenirNext-Medium"

        // Best Scores Panel
        let bestPanelWidth = panelWidth - 80
        let bestPanelHeight: CGFloat = 90
        let bestPanel = SKShapeNode(rectOf: CGSize(width: bestPanelWidth, height: bestPanelHeight), cornerRadius: 16)
        bestPanel.fillColor = SKColor(red: 0.08, green: 0.12, blue: 0.18, alpha: 0.9)
        bestPanel.strokeColor = SKColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 0.5)
        bestPanel.lineWidth = 1.5
        bestPanel.position = CGPoint(x: 0, y: -25)
        bestPanel.zPosition = 1001.5

//        // Star Icon
//        starIcon.text = "★"
//        starIcon.fontSize = 14
//        starIcon.fontColor = SKColor(red: 1.0, green: 0.8, blue: 0.2, alpha: 1.0)
//        starIcon.position = CGPoint(x: bestPanel.position.x - bestPanelWidth/2 + 30, y: bestPanel.position.y + bestPanelHeight/2 - 25)
//        starIcon.zPosition = 1002

        // "Best Scores" Title
        bestScoresTitleLabel.text = "Best Scores :"
        bestScoresTitleLabel.fontSize = 16
        bestScoresTitleLabel.fontColor = .white
        bestScoresTitleLabel.horizontalAlignmentMode = .left
        bestScoresTitleLabel.position = CGPoint(x: starIcon.position.x + 15, y: starIcon.position.y)
        bestScoresTitleLabel.verticalAlignmentMode = .center
        bestScoresTitleLabel.zPosition = 1002
        bestScoresTitleLabel.fontName = "AvenirNext-Bold"

        // Top-3 Score Labels
        bestRankLabels = (0..<3).map { _ in SKLabelNode(fontNamed: "AvenirNext-Heavy") }
        bestValueLabels = (0..<3).map { _ in SKLabelNode(fontNamed: "AvenirNext-Medium") }

        for i in 0..<3 {
            let isSecondColumn = (i == 1)
            let baseX = bestPanel.position.x + (isSecondColumn ? 30 : -bestPanelWidth/2 + 30)
            let rowY = bestPanel.position.y - (i < 2 ? 5 : 30)

            let rank = bestRankLabels[i]
            rank.text = "#\(i+1):"
            rank.fontSize = 14
            rank.fontColor = .white
            rank.horizontalAlignmentMode = .left
            rank.position = CGPoint(x: baseX, y: rowY)
            rank.zPosition = 1002

            let value = bestValueLabels[i]
            value.text = "--"
            value.fontSize = 14
            value.fontColor = .white
            value.horizontalAlignmentMode = .left
            value.position = CGPoint(x: baseX + 28, y: rowY)
            value.zPosition = 1002
        }

        // Play Again Button
        let buttonSize = CGSize(width: panelWidth - 120, height: 52)
        let buttonRect = CGRect(x: -buttonSize.width * 0.5, y: -buttonSize.height * 0.5, width: buttonSize.width, height: buttonSize.height)
        
        playAgainGlow.path = CGPath(roundedRect: buttonRect.insetBy(dx: -5, dy: -5), cornerWidth: 26, cornerHeight: 26, transform: nil)
        playAgainGlow.strokeColor = SKColor(red: 0.0, green: 0.9, blue: 0.8, alpha: 0.5)
        playAgainGlow.lineWidth = 4
        playAgainGlow.glowWidth = 10
        playAgainGlow.position = CGPoint(x: 0, y: -panelHeight * 0.5 + 50)
        playAgainGlow.zPosition = 1001.8
        
        playAgainButton.path = CGPath(roundedRect: buttonRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        playAgainButton.fillColor = SKColor(red: 0.1, green: 0.15, blue: 0.2, alpha: 0.9)
        playAgainButton.strokeColor = SKColor(red: 0.2, green: 0.8, blue: 0.7, alpha: 0.7)
        playAgainButton.lineWidth = 1.5
        playAgainButton.position = playAgainGlow.position
        playAgainButton.zPosition = 1002
        playAgainButton.name = "playAgainButton"
        
        playAgainLabel.text = "Play Again"
        playAgainLabel.fontSize = 20
        playAgainLabel.fontColor = .white
        playAgainLabel.position = .zero
        playAgainLabel.fontName = "AvenirNext-Bold"
        playAgainLabel.verticalAlignmentMode = .center
        if playAgainLabel.parent == nil { playAgainButton.addChild(playAgainLabel) }

        // Assemble Popup
        if gameOverPopup.parent == nil { addChild(gameOverPopup) }
        gameOverPopup.removeAllChildren() // Clear previous elements
        gameOverPopup.addChild(popupDim)
        gameOverPopup.addChild(popupGlow)
        gameOverPopup.addChild(popupPanel)
        gameOverPopup.addChild(popupTitleLabel)
        gameOverPopup.addChild(popupFinalScoreLabel)
        gameOverPopup.addChild(popupScoreValueLabel)
        gameOverPopup.addChild(bestPanel)
        gameOverPopup.addChild(starIcon)
        gameOverPopup.addChild(bestScoresTitleLabel)
        bestRankLabels.forEach { gameOverPopup.addChild($0) }
        bestValueLabels.forEach { gameOverPopup.addChild($0) }
        gameOverPopup.addChild(playAgainGlow)
        gameOverPopup.addChild(playAgainButton)
        gameOverPopup.addChild(confettiContainer)
        gameOverPopup.isHidden = true
    }

    private func showGameOverPopup() {
        // Update score value
        popupScoreValueLabel.text = "\(score)"
        // Update and persist best scores; determine if a new record was set
        let previous = bestScores
        bestScores = updateBestScores(with: score)
        saveBestScores(bestScores)
        let beatRecord = bestScores != previous

        // Render best scores (bold ranks, regular values)
        for i in 0..<3 {
            let value = i < bestScores.count ? bestScores[i] : 0
            bestRankLabels[i].text = "#\(i+1):"
            bestValueLabels[i].text = value > 0 ? "\(value)" : "--"
        }

        gameOverPopup.isHidden = false
        popupDim.isHidden = false
        // Enhanced pop animation with glow pulse
        gameOverPopup.setScale(0.88)
        gameOverPopup.alpha = 0
        let fade = SKAction.fadeAlpha(to: 1.0, duration: 0.15)
        let pop = SKAction.sequence([
            .scale(to: 1.05, duration: 0.15),
            .scale(to: 1.0, duration: 0.12)
        ])
        let glowPulse = SKAction.repeatForever(.sequence([
            .fadeAlpha(to: 0.6, duration: 1.5),
            .fadeAlpha(to: 1.0, duration: 1.5)
        ]))
        popupGlow.run(glowPulse)
        gameOverPopup.run(.group([fade, pop]))

        // Confetti if new best score achieved
        confettiContainer.removeAllChildren()
        confettiContainer.position = .zero
        if beatRecord { spawnConfetti(in: confettiContainer, count: 120) }
    }

    private func hideGameOverPopup() {
        gameOverPopup.isHidden = true
        popupDim.isHidden = true
    }

    // legacy restart button removed

    // Note: main touch handlers are above; no duplicates here.
}

// MARK: - Minimal enemy spawning
extension GameScene {
    private enum EnemyPattern { case straight, zigzag, wave, dive }

    private func spawnRandomEnemy() {
        let scale: CGFloat = CGFloat.random(in: 1.2...2.0)
        let size = CGSize(width: 28 * scale, height: 22 * scale)
        // Use image set names (group path is not part of the name)
        let names = ["enemy1", "enemy2"]
        let chosen = names.randomElement()!
        let warm = SKColor(red: CGFloat.random(in: 0.7...1.0), green: CGFloat.random(in: 0.2...0.5), blue: CGFloat.random(in: 0.1...0.3), alpha: 1)
        // Elite chance scales with level
        let isElite = Int.random(in: 0...100) < min(10 + level * 5, 50)
        let hp = isElite ? 3 + min(level / 2, 4) : 1
        let speedBoost: CGFloat = isElite ? 40 : 0
        let enemy = EnemyNode(size: size, color: warm, hp: hp, speed: 180 + speedBoost, scoreValue: isElite ? 3 : 1, textureName: chosen, isElite: isElite)
        let margin: CGFloat = 20
        let x = CGFloat.random(in: margin...(self.size.width - margin))
        enemy.position = CGPoint(x: x, y: self.size.height + size.height)
        addChild(enemy)
        // Decide movement pattern depending on level
        let roll = Int.random(in: 0...100)
        let pattern: EnemyPattern
        if isElite {
            // Elite patterns are tighter/faster
            pattern = [.zigzag, .wave, .dive].randomElement()!
        } else if roll < min(40 + level * 3, 70) {
            pattern = .zigzag
        } else if roll < min(70 + level * 2, 90) {
            pattern = .wave
        } else if roll < min(85 + level, 95) {
            pattern = .dive
        } else {
            pattern = .straight
        }
        applyPattern(pattern, to: enemy)

        // All enemies face downward (pointing down the screen)
        enemy.zRotation = .pi // 180 degrees to face down

        // Some enemies shoot back toward the player (chance scales with level)
        if Int.random(in: 0...100) < min((isElite ? 40 : 20) + level * 5, 80) {
            scheduleEnemyFire(from: enemy, towardPlayer: true, rate: max(0.6, 1.8 - Double(level) * 0.1))
        }

        // Occasionally spawn a small V formation accompanying this enemy
        if Int.random(in: 0...100) < min(10 + level * 2, 35) {
            spawnVFormation(aroundX: x, countPerSide: 2, spacing: 36)
        }
    }

    private func applyPattern(_ pattern: EnemyPattern, to enemy: EnemyNode) {
        let speed = max(80, enemy.moveSpeed + CGFloat(level) * 12)
        let totalTravel = self.size.height + enemy.sprite.size.height * 2
        switch pattern {
        case .straight:
            let duration = TimeInterval(totalTravel / speed)
            enemy.run(.sequence([.moveBy(x: 0, y: -totalTravel, duration: duration), .removeFromParent()]))
        case .zigzag:
            let step: TimeInterval = 0.3
            let steps = Int(ceil(Double(totalTravel / speed) / step))
            var actions: [SKAction] = []
            // tighter formations at higher levels
            let baseAmp = min(self.size.width * 0.25, 120)
            let amp = max(40, baseAmp - CGFloat(level) * 6)
            for i in 0..<steps {
                let dir: CGFloat = (i % 2 == 0) ? 1 : -1
                let dx = amp * dir
                let dy = -speed * CGFloat(step)
                actions.append(.moveBy(x: dx, y: dy, duration: step))
            }
            enemy.run(.sequence(actions + [.removeFromParent()]))
        case .wave:
            let step: TimeInterval = 0.2
            let steps = Int(ceil(Double(totalTravel / speed) / step))
            var actions: [SKAction] = []
            let baseAmp = min(self.size.width * 0.18, 90)
            let amp = max(30, baseAmp - CGFloat(level) * 4)
            for i in 0..<steps {
                let phase = CGFloat(i) * .pi / 6
                let dx = sin(phase) * amp
                let dy = -speed * CGFloat(step)
                actions.append(.moveBy(x: dx, y: dy, duration: step))
            }
            enemy.run(.sequence(actions + [.removeFromParent()]))
        case .dive:
            let target = player?.position ?? CGPoint(x: self.size.width * 0.5, y: 0)
            let dx = target.x - enemy.position.x
            let dy = target.y - enemy.position.y
            let dist = max(10, hypot(dx, dy))
            let duration = TimeInterval(dist / (speed * 1.3))
            // Only allow slight tilt, never backwards rotation
            let maxTilt: CGFloat = .pi / 6 // 30 degrees max tilt
            let targetRotation = atan2(dx, -abs(dy)) // Always face downward
            enemy.zRotation = .pi + max(-maxTilt, min(maxTilt, targetRotation))
            enemy.run(.sequence([.moveBy(x: dx, y: dy, duration: duration), .removeFromParent()]))
        }
    }

    private func spawnVFormation(aroundX x: CGFloat, countPerSide: Int, spacing: CGFloat) {
        let baseY = self.size.height + 30
        for i in 1...countPerSide {
            for dir in [-1, 1] {
                let nx = x + CGFloat(dir) * spacing * CGFloat(i)
                if nx < 20 || nx > self.size.width - 20 { continue }
                let scale: CGFloat = 1.2
                let size = CGSize(width: 28 * scale, height: 22 * scale)
                let name = ["enemy1", "enemy2"].randomElement()!
                let warm = SKColor(red: CGFloat.random(in: 0.7...1.0), green: CGFloat.random(in: 0.2...0.5), blue: CGFloat.random(in: 0.1...0.3), alpha: 1)
                let e = EnemyNode(size: size, color: warm, hp: 1, speed: 180, scoreValue: 1, textureName: name)
                e.position = CGPoint(x: nx, y: baseY + CGFloat(i) * 16)
                e.zRotation = .pi // Face downward
                addChild(e)
                applyPattern(.straight, to: e)
            }
        }
    }

    private func scheduleEnemyFire(from node: SKNode, towardPlayer: Bool, rate: TimeInterval) {
        let fire = SKAction.run { [weak self, weak node] in
            guard let self = self, let node = node else { return }
            self.spawnEnemyBullet(from: node, towardPlayer: towardPlayer)
        }
        node.run(.repeatForever(.sequence([fire, .wait(forDuration: rate)])))
    }

    private func spawnEnemyBullet(from node: SKNode, towardPlayer: Bool) {
        let r: CGFloat = max(3, min(self.size.width, self.size.height) * 0.006)
        let b = SKShapeNode(circleOfRadius: r)
        b.fillColor = .red
        b.strokeColor = .orange
        b.glowWidth = r
        b.zPosition = 18
        b.position = node.position
        let body = SKPhysicsBody(circleOfRadius: r)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.enemyBullet
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player
        b.physicsBody = body
        addChild(b)

        let speed: CGFloat = max(220, self.size.height * 0.55)
        var vx: CGFloat = 0
        var vy: CGFloat = -speed
        if towardPlayer, let p = player {
            let dx = p.position.x - node.position.x
            let dy = p.position.y - node.position.y
            let d = max(1, hypot(dx, dy))
            // Only allow downward movement (enemies can't shoot up)
            vx = dx / d * speed
            vy = min(vy, dy / d * speed) // Ensure vy is always negative (downward)
        }
        let duration: TimeInterval = 3.0
        b.run(.sequence([.moveBy(x: vx * duration, y: vy * duration, duration: duration), .removeFromParent()]))
    }

    // MARK: - Helper Functions
    private func cleanupDuplicateLabels() {
        // Remove any duplicate level labels
        enumerateChildNodes(withName: "DEBUG_LEVEL_LABEL") { node, _ in
            if node !== self.levelLabel {
                node.removeFromParent()
            }
        }
        
        // Remove any legacy labels named differently
        enumerateChildNodes(withName: "levelLabel") { node, _ in
            if node !== self.levelLabel {
                node.removeFromParent()
            }
        }
        
        // Remove any SKLabelNode near the level label that isn't the main label
        let tolerance: CGFloat = 20
        let targetY = levelLabel.position.y
        let targetX = levelLabel.position.x
        for node in children {
            guard node !== levelLabel, let label = node as? SKLabelNode else { continue }
            let withinX = abs(label.position.x - targetX) <= tolerance
            let withinY = abs(label.position.y - targetY) <= tolerance
            if withinX && withinY {
                label.removeFromParent()
            }
        }
    }
    
    // MARK: - Scoring
    func addScore(_ amount: Int) {
        score += amount
        scoreLabel.text = "Score: \(score)"
        let newLevel = max(1, score / 20 + 1)
        if newLevel != level {
            level = newLevel
            levelLabel.text = "Lv \(level)"
            spawnInterval = max(0.6, 1.5 - Double(level - 1) * 0.1)
            levelLabel.run(.sequence([.scale(to: 1.2, duration: 0.08), .scale(to: 1.0, duration: 0.12)]))
        cleanupDuplicateLabels()
            
            // Spawn an aid (life supply) at the start of each new level
            spawnAid()

            // Reset aid spawn timer for new level
            aidSpawnTimer = 0
            
            // Weapon spawns are handled by PowerUpManager; no legacy bullets drop
            
            // Change background for new level
            changeBackgroundForLevel(newLevel)
        }
    }

    // MARK: - Player damage
    func playerHit() {
        guard lives > 0 else { return }
        lives -= 1
        livesCountLabel.text = "x\(lives)"
        player?.showDamageFlash()
        layoutLivesUI()
        // Flash without shifting position
        livesContainer.run(.sequence([
            .fadeAlpha(to: 0.75, duration: 0.06),
            .fadeAlpha(to: 1.0, duration: 0.06)
        ]))
        if lives <= 0 { gameOver() }
    }
    
    // MARK: - Aid collection
    func collectAid() {
        // Restore one life (no maximum limit)
        lives += 1
        livesCountLabel.text = "x\(lives)"
        layoutLivesUI()
        // Flash without shifting position
        livesContainer.run(.sequence([
            .fadeAlpha(to: 0.75, duration: 0.06),
            .fadeAlpha(to: 1.0, duration: 0.06)
        ]))
    }

    private func gameOver() {
        isGameOver = true
        // Stop player actions and scene spawns
        removeAllActions()
        player?.removeAllActions()
        showGameOverPopup()
    }

    private func restartGame() {
        isGameOver = false
        score = 0
        lives = 3
        level = 1
        coins = 0
        
        // Reset all labels with proper formatting
        scoreLabel.text = "Score: 0"
        scoreLabel.fontColor = .white
        livesCountLabel.text = "x3"
        levelLabel.text = "Lv 1"
        levelLabel.fontColor = .white
        levelLabel.removeAllChildren()
        coinsLabel.text = "Coins: 0"
        coinsLabel.fontColor = .yellow
        
        // Remove any duplicate level labels
        cleanupDuplicateLabels()
        
        hideGameOverPopup()
        lastUpdateTime = 0
        spawnInterval = 1.5
        spawnTimer = spawnInterval
        
        // Reset touch state
        activeTouch = nil
        touchOffset = .zero
        
        // Reset player position and state
        player?.position = CGPoint(x: size.width * 0.5, y: size.height * 0.18)
        player?.removeAllActions()
        player?.stopAutoFire()
        // Ensure weapon system is properly configured
        player?.configureSystems(in: self)
        
        // Reset aid spawn timer
        aidSpawnTimer = 0
        
        // Legacy bullets power-up no longer used
        
        // Reset power-up manager
        powerUpManager.reset()
        
        // Reset background to level 1
        changeBackgroundForLevel(1)
        layoutLivesUI()
        
        // Remove all enemies, bullets, power-ups, and coins
        enumerateChildNodes(withName: "//*") { node, _ in
            if let body = node.physicsBody {
                if body.categoryBitMask == PhysicsCategory.enemy || 
                   body.categoryBitMask == PhysicsCategory.playerBullet ||
                   body.categoryBitMask == PhysicsCategory.enemyBullet ||
                   body.categoryBitMask == PhysicsCategory.powerUp ||
                   body.categoryBitMask == PhysicsCategory.pickup {
                    node.removeFromParent()
                }
            }
        }
    }

    // MARK: - HUD Layout
    private func layoutLivesUI(withTopSafe topSafe: CGFloat) {
        // Keep container's Y as-is (pinned), only adjust X when width changes
        let paddingRight: CGFloat = 12
        livesContainer.position.x = size.width - paddingRight

        // Layout: [heart][space][label] aligned to the right edge, top-aligned
        // Place label at container's top (y = 0 for top alignment)
        livesCountLabel.position = CGPoint(x: 0, y: 0)
        let spacing: CGFloat = 6
        let labelWidth = livesCountLabel.frame.width
        let heartWidth = livesLabel.frame.width
        livesLabel.position = CGPoint(x: -(labelWidth + spacing), y: 0)
    }

    private func layoutLivesUI() {
        #if canImport(UIKit)
        // Do not change Y here to keep pinning; only update internal layout
        #else
        // no-op
        #endif
        layoutLivesUI(withTopSafe: 0)
    }

    // MARK: - Texture Helpers
    private func createGradientTexture(size: CGSize) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            
            // Create gradient from dark blue to lighter blue
            let colors = [
                UIColor(red: 0.1, green: 0.2, blue: 0.4, alpha: 0.3).cgColor,
                UIColor(red: 0.05, green: 0.1, blue: 0.25, alpha: 0.1).cgColor,
                UIColor(red: 0.02, green: 0.05, blue: 0.15, alpha: 0.05).cgColor
            ]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), 
                                    colors: colors as CFArray, 
                                    locations: [0, 0.5, 1])!
            
            cg.drawLinearGradient(gradient, 
                                start: CGPoint(x: 0, y: size.height), 
                                end: CGPoint(x: 0, y: 0), 
                                options: [])
        }
        return SKTexture(image: image)
    }
    
    private func createHeartTexture(size: CGSize) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)

            // Flip to SpriteKit coordinate space convenience
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)

            // Heart path
            let w = size.width
            let h = size.height
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: -h * 0.2))
            path.addCurve(to: CGPoint(x: 0, y: -h * 0.2),
                          controlPoint1: CGPoint(x: -w * 0.5, y: -h * 0.65),
                          controlPoint2: CGPoint(x: -w * 0.9, y: h * 0.15))
            path.addArc(withCenter: CGPoint(x: -w * 0.25, y: -h * 0.1), radius: min(w, h) * 0.25, startAngle: 0, endAngle: .pi, clockwise: true)
            path.addArc(withCenter: CGPoint(x: w * 0.25, y: -h * 0.1), radius: min(w, h) * 0.25, startAngle: .pi, endAngle: 0, clockwise: true)
            path.addCurve(to: CGPoint(x: 0, y: -h * 0.2),
                          controlPoint1: CGPoint(x: w * 0.9, y: h * 0.15),
                          controlPoint2: CGPoint(x: w * 0.5, y: -h * 0.65))

            cg.setFillColor(UIColor.red.cgColor)
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.7).cgColor)
            cg.setLineWidth(1.5)
            cg.addPath(path.cgPath)
            cg.drawPath(using: .fillStroke)
        }
        return SKTexture(image: image)
    }

    // MARK: - Best Scores Persistence
    private func loadBestScores() -> [Int] {
        let arr = UserDefaults.standard.array(forKey: bestScoresKey) as? [Int] ?? []
        return Array(arr.prefix(3))
    }
    private func saveBestScores(_ scores: [Int]) {
        let top = Array(scores.prefix(3))
        UserDefaults.standard.set(top, forKey: bestScoresKey)
    }
    private func updateBestScores(with newScore: Int) -> [Int] {
        var list = loadBestScores()
        list.append(newScore)
        list.sort(by: >)
        return Array(list.prefix(3))
    }

    // MARK: - Confetti
    private func spawnConfetti(in container: SKNode, count: Int) {
        let colors: [SKColor] = [.systemRed, .systemBlue, .systemYellow, .systemGreen, .systemPink, .systemOrange]
        let area = CGSize(width: size.width * 0.8, height: size.height * 0.5)
        for _ in 0..<count {
            let s = CGFloat.random(in: 3...6)
            let node = SKShapeNode(rectOf: CGSize(width: s, height: s))
            node.fillColor = colors.randomElement() ?? .white
            node.strokeColor = .clear
            node.zPosition = 1200
            node.position = CGPoint(x: CGFloat.random(in: -area.width/2...area.width/2), y: area.height/2)
            container.addChild(node)
            let dx = CGFloat.random(in: -120...120)
            let dy = CGFloat.random(in: (-260)...(-160))
            let rot = CGFloat.random(in: -2...2)
            let dur = TimeInterval.random(in: 1.2...1.8)
            let fade = SKAction.fadeOut(withDuration: dur)
            let move = SKAction.moveBy(x: dx, y: dy, duration: dur)
            let spin = SKAction.rotate(byAngle: rot, duration: dur)
            node.run(.sequence([.group([fade, move, spin]), .removeFromParent()]))
        }
    }
    
    // MARK: - Aid System
    private func checkAidSpawnCondition() {
        // Only spawn aid if: 1 life left AND 7 points or less to next level AND cooldown is ready
        guard lives == 1 && aidSpawnTimer <= 0 else { return }
        
        let nextLevelScore = level * 20
        let pointsToNextLevel = nextLevelScore - score
        
        if pointsToNextLevel <= 7 {
            spawnAid()
            aidSpawnTimer = aidSpawnCooldown // 2 second cooldown between spawns
        }
    }
    
    private func spawnAid() {
        // Try to load aid.png from assets
        let aidTexture: SKTexture
        if let image = UIImage(named: "aid") {
            aidTexture = SKTexture(image: image)
        } else {
            // Fallback: create a simple aid texture
            aidTexture = createAidTexture()
        }
        
        let aid = SKSpriteNode(texture: aidTexture)
        aid.size = CGSize(width: 32, height: 32)
        aid.position = CGPoint(x: CGFloat.random(in: 50...(size.width - 50)), y: size.height + 50)
        aid.zPosition = 5 // Lower than player (zPosition 10) to avoid blocking
        aid.isUserInteractionEnabled = false // Don't interfere with touch
        aid.name = "DEBUG_AID"
        
        // Physics body
        let body = SKPhysicsBody(rectangleOf: aid.size)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.powerUp
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player
        aid.physicsBody = body
        
        addChild(aid)
        
        // Make it fall down slowly
        let fallDistance = size.height + 100
        let fallDuration: TimeInterval = 4.0
        aid.run(.sequence([
            .moveBy(x: 0, y: -fallDistance, duration: fallDuration),
            .removeFromParent()
        ]))
    }
    
    private func createAidTexture() -> SKTexture {
        let size = CGSize(width: 32, height: 32)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)
            
            // Draw a simple cross/plus symbol for aid
            cg.setFillColor(UIColor.green.cgColor)
            cg.setStrokeColor(UIColor.white.cgColor)
            cg.setLineWidth(2)
            
            // Vertical line
            cg.addRect(CGRect(x: -3, y: -12, width: 6, height: 24))
            cg.fillPath()
            cg.addRect(CGRect(x: -3, y: -12, width: 6, height: 24))
            cg.strokePath()
            
            // Horizontal line
            cg.addRect(CGRect(x: -12, y: -3, width: 24, height: 6))
            cg.fillPath()
            cg.addRect(CGRect(x: -12, y: -3, width: 24, height: 6))
            cg.strokePath()
        }
        return SKTexture(image: image)
    }
    
    // MARK: - Bullets Power-Up System
    // Legacy bullets power-up API removed
    
    // MARK: - Dynamic Background System
    private func changeBackgroundForLevel(_ level: Int) {
        // Remove current background layer
        currentBackgroundLayer?.removeFromParent()
        
        // Create new background based on level
        let backgroundTexture = createBackgroundForLevel(level)
        let backgroundLayer = SKSpriteNode(texture: backgroundTexture)
        backgroundLayer.size = size
        backgroundLayer.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backgroundLayer.zPosition = -10 // Behind everything
        backgroundLayer.name = "levelBackground"
        
        addChild(backgroundLayer)
        currentBackgroundLayer = backgroundLayer
        
        // Animate the background change
        backgroundLayer.alpha = 0
        backgroundLayer.run(.fadeIn(withDuration: 1.0))
    }
    
    private func createBackgroundForLevel(_ level: Int) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            
            // Base space colors that change with level
            let baseColors = getColorsForLevel(level)
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), 
                                    colors: [baseColors.0, baseColors.1, baseColors.2] as CFArray, 
                                    locations: [0, 0.5, 1])!
            
            // Draw gradient background
            cg.drawLinearGradient(gradient, 
                                start: CGPoint(x: 0, y: size.height), 
                                end: CGPoint(x: 0, y: 0), 
                                options: [])
            
            // Add level-specific elements
            addLevelSpecificElements(to: cg, level: level)
        }
        return SKTexture(image: image)
    }
    
    private func getColorsForLevel(_ level: Int) -> (CGColor, CGColor, CGColor) {
        switch level {
        case 1:
            // Deep space - dark blue/purple
            return (UIColor(red: 0.05, green: 0.05, blue: 0.2, alpha: 1).cgColor,
                   UIColor(red: 0.1, green: 0.05, blue: 0.3, alpha: 1).cgColor,
                   UIColor(red: 0.05, green: 0.1, blue: 0.4, alpha: 1).cgColor)
        case 2:
            // Nebula - purple/pink
            return (UIColor(red: 0.2, green: 0.05, blue: 0.3, alpha: 1).cgColor,
                   UIColor(red: 0.3, green: 0.1, blue: 0.4, alpha: 1).cgColor,
                   UIColor(red: 0.4, green: 0.15, blue: 0.5, alpha: 1).cgColor)
        case 3:
            // Red nebula - red/orange
            return (UIColor(red: 0.3, green: 0.05, blue: 0.1, alpha: 1).cgColor,
                   UIColor(red: 0.4, green: 0.1, blue: 0.15, alpha: 1).cgColor,
                   UIColor(red: 0.5, green: 0.15, blue: 0.2, alpha: 1).cgColor)
        case 4:
            // Green nebula - green/teal
            return (UIColor(red: 0.05, green: 0.2, blue: 0.1, alpha: 1).cgColor,
                   UIColor(red: 0.1, green: 0.3, blue: 0.2, alpha: 1).cgColor,
                   UIColor(red: 0.15, green: 0.4, blue: 0.3, alpha: 1).cgColor)
        case 5:
            // Golden nebula - gold/yellow
            return (UIColor(red: 0.3, green: 0.2, blue: 0.05, alpha: 1).cgColor,
                   UIColor(red: 0.4, green: 0.3, blue: 0.1, alpha: 1).cgColor,
                   UIColor(red: 0.5, green: 0.4, blue: 0.15, alpha: 1).cgColor)
        default:
            // Cycle through colors for higher levels
            let cycleLevel = ((level - 1) % 5) + 1
            return getColorsForLevel(cycleLevel)
        }
    }
    
    private func addLevelSpecificElements(to cg: CGContext, level: Int) {
        // Add some stars and nebula effects
        let starCount = 20 + (level * 5)
        for _ in 0..<starCount {
            let x = CGFloat.random(in: 0...size.width)
            let y = CGFloat.random(in: 0...size.height)
            let brightness = CGFloat.random(in: 0.3...1.0)
            let starSize = CGFloat.random(in: 1...3)
            
            cg.setFillColor(UIColor(white: brightness, alpha: 1).cgColor)
            cg.addEllipse(in: CGRect(x: x - starSize/2, y: y - starSize/2, width: starSize, height: starSize))
            cg.fillPath()
        }
        
        // Add nebula clouds for higher levels
        if level >= 2 {
            let cloudCount = min(level - 1, 4)
            for _ in 0..<cloudCount {
                let x = CGFloat.random(in: 0...size.width)
                let y = CGFloat.random(in: 0...size.height)
                let cloudSize = CGFloat.random(in: 50...150)
                let alpha = CGFloat.random(in: 0.1...0.3)
                
                cg.setFillColor(UIColor(white: 0.8, alpha: alpha).cgColor)
                cg.addEllipse(in: CGRect(x: x - cloudSize/2, y: y - cloudSize/2, width: cloudSize, height: cloudSize))
                cg.fillPath()
            }
        }
    }
    
    // MARK: - Coin System
    private func spawnRandomCoin() {
        // Randomly choose coin type (coin1, coin2, coin3)
        let coinTypes = ["coin1", "coin2", "coin3"]
        let chosenCoin = coinTypes.randomElement()!
        let coinValue = Int(String(chosenCoin.last!))! // Extract number from coin1/coin2/coin3
        
        // Try to load coin assets (coin1.png, coin2.png, coin3.png)
        let coinTexture: SKTexture
        if let image = UIImage(named: chosenCoin) {
            coinTexture = SKTexture(image: image)
        } else {
            // Fallback: create a simple coin texture
            coinTexture = createCoinTexture(value: coinValue)
        }
        
        let coin = SKSpriteNode(texture: coinTexture)
        coin.size = CGSize(width: 24, height: 24)
        coin.position = CGPoint(x: CGFloat.random(in: 30...(size.width - 30)), y: size.height + 30)
        coin.zPosition = 5 // Lower than player to avoid blocking
        coin.isUserInteractionEnabled = false
        coin.name = "DEBUG_COIN_\(coinValue)"
        
        // Physics body
        let body = SKPhysicsBody(rectangleOf: coin.size)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.pickup
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player
        coin.physicsBody = body
        
        addChild(coin)
        
        // Make it fall down slowly with slight sway
        let fallDistance = size.height + 60
        let fallDuration: TimeInterval = 4.0
        let swayAmount: CGFloat = 20
        let swayDuration: TimeInterval = 1.0
        
        let swayLeft = SKAction.moveBy(x: -swayAmount, y: 0, duration: swayDuration)
        let swayRight = SKAction.moveBy(x: swayAmount, y: 0, duration: swayDuration)
        let sway = SKAction.sequence([swayLeft, swayRight])
        let fall = SKAction.moveBy(x: 0, y: -fallDistance, duration: fallDuration)
        
        coin.run(.sequence([
            .group([sway, fall]),
            .removeFromParent()
        ]))
    }
    
    private func createCoinTexture(value: Int) -> SKTexture {
        let size = CGSize(width: 24, height: 24)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)
            
            // Different colors for different coin values
            let colors: [UIColor] = [
                UIColor.yellow,      // coin1 - yellow
                UIColor.orange,      // coin2 - orange  
                UIColor.systemPink   // coin3 - pink
            ]
            let color = colors[min(value - 1, colors.count - 1)]
            
            // Draw coin circle
            let radius: CGFloat = 10
            cg.setFillColor(color.cgColor)
            cg.setStrokeColor(UIColor.white.cgColor)
            cg.setLineWidth(2)
            cg.addEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            cg.fillPath()
            cg.addEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            cg.strokePath()
            
            // Draw value number
            let font = UIFont.boldSystemFont(ofSize: 12)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: UIColor.white
            ]
            let valueString = "\(value)"
            let textSize = valueString.size(withAttributes: attributes)
            let textRect = CGRect(x: -textSize.width/2, y: -textSize.height/2, width: textSize.width, height: textSize.height)
            valueString.draw(in: textRect, withAttributes: attributes)
        }
        return SKTexture(image: image)
    }
    
    func collectCoin(_ value: Int) {
        coins += value
        coinsLabel.text = "Coins: \(coins)"
        
        // Visual feedback
        coinsLabel.run(.sequence([
            .scale(to: 1.3, duration: 0.1),
            .scale(to: 1.0, duration: 0.1)
        ]))
    }
    
    // MARK: - Power-Up System
    private func spawnPowerUp(_ type: PowerUpType) {
        // Check on-screen limit
        let currentPowerUps = children.filter { $0.physicsBody?.categoryBitMask == PhysicsCategory.powerUp }
        if currentPowerUps.count >= maxPowerUpsOnScreen {
            // Remove oldest power-up
            if let oldest = currentPowerUps.first {
                oldest.removeFromParent()
            }
        }
        
        // Load asset from Munitions folder
        let powerUpTexture: SKTexture
        let assetName = type.rawValue
        
        // Try multiple possible paths
        if let image = UIImage(named: assetName) {
            powerUpTexture = SKTexture(image: image)
            print("✅ Loaded asset: \(assetName)")
        } else if let image = UIImage(named: "Munitions/\(assetName)") {
            powerUpTexture = SKTexture(image: image)
            print("✅ Loaded asset: Munitions/\(assetName)")
        } else {
            // Fallback texture
            powerUpTexture = createPowerUpFallbackTexture(for: type)
            print("❌ Asset not found: \(assetName) or Munitions/\(assetName), using fallback")
        }
        
        let powerUp = SKSpriteNode(texture: powerUpTexture)
        powerUp.size = CGSize(width: 32, height: 32)
        powerUp.position = CGPoint(x: CGFloat.random(in: 30...(size.width - 30)), y: size.height + 30)
        powerUp.zPosition = 5
        powerUp.isUserInteractionEnabled = false
        powerUp.name = "DEBUG_POWERUP_\(type.rawValue)"
        
        // Physics body
        let body = SKPhysicsBody(rectangleOf: powerUp.size)
        body.isDynamic = true
        body.affectedByGravity = false
        body.categoryBitMask = PhysicsCategory.powerUp
        body.collisionBitMask = PhysicsCategory.none
        body.contactTestBitMask = PhysicsCategory.player
        powerUp.physicsBody = body
        
        addChild(powerUp)
        
        // Animate falling
        let fallDistance = size.height + 60
        let fallDuration: TimeInterval = 4.0
        powerUp.run(.sequence([
            .moveBy(x: 0, y: -fallDistance, duration: fallDuration),
            .removeFromParent()
        ]))
        
        // Notify manager
        powerUpManager.spawnPowerUp(type)
    }
    
    private func createPowerUpFallbackTexture(for type: PowerUpType) -> SKTexture {
        let size = CGSize(width: 32, height: 32)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            cg.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            cg.scaleBy(x: 1, y: -1)
            
            let colors: [UIColor] = [
                .systemBlue,    // X2
                .systemGreen,   // X3
                .systemRed,     // X4
                .systemOrange   // Bomb
            ]
            
            let colorIndex: Int
            switch type {
            case .weaponX2: colorIndex = 0
            case .weaponX3: colorIndex = 1
            case .weaponX4: colorIndex = 2
            case .bomb: colorIndex = 3
            }
            
            let color = colors[colorIndex]
            let radius: CGFloat = 14
            
            cg.setFillColor(color.cgColor)
            cg.setStrokeColor(UIColor.white.cgColor)
            cg.setLineWidth(2)
            cg.addEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            cg.fillPath()
            cg.addEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            cg.strokePath()
        }
        return SKTexture(image: image)
    }
    
    func collectPowerUp(_ type: PowerUpType) {
        switch type {
        case .weaponX2:
            powerUpManager.activateWeapon(.x2)
            player?.weaponSystem?.setWeaponMode(.x2)
        case .weaponX3:
            powerUpManager.activateWeapon(.x3())
            player?.weaponSystem?.setWeaponMode(.x3())
        case .weaponX4:
            powerUpManager.activateWeapon(.x4())
            player?.weaponSystem?.setWeaponMode(.x4())
        case .bomb:
            powerUpManager.activateBomb()
            explodeAllEnemies()
        }
        
        // Visual feedback
        levelLabel.run(.sequence([
            .scale(to: 1.3, duration: 0.1),
            .scale(to: 1.0, duration: 0.1)
        ]))
    }
    
    private func explodeAllEnemies() {
        // Find all enemies and create explosion effects
        enumerateChildNodes(withName: "//*") { node, _ in
            if let body = node.physicsBody, body.categoryBitMask == PhysicsCategory.enemy {
                // Create explosion effect
                let explosion = SKShapeNode(circleOfRadius: 30)
                explosion.fillColor = .orange
                explosion.strokeColor = .red
                explosion.glowWidth = 10
                explosion.position = node.position
                explosion.zPosition = 15
                self.addChild(explosion)
                
                // Animate explosion
                explosion.run(.sequence([
                    .scale(to: 2.0, duration: 0.2),
                    .fadeOut(withDuration: 0.3),
                    .removeFromParent()
                ]))
                
                // Remove enemy
                node.removeFromParent()
            }
        }
    }
}

