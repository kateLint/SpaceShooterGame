import Foundation
import Combine

// MARK: - Weapon Modes
enum WeaponMode {
    case single
    case x2
    case x3(outerAngle: CGFloat = 15)
    case x4(innerOffset: CGFloat = 0.5, outerOffset: CGFloat = 1.5)
    
    var bulletCount: Int {
        switch self {
        case .single: return 1
        case .x2: return 2
        case .x3: return 3
        case .x4: return 4
        }
    }
    
    var duration: TimeInterval {
        return 10.0 // All weapons last 10 seconds
    }
}

// MARK: - Power-Up Types
enum PowerUpType: String, CaseIterable {
    case weaponX2 = "bullet2"
    case weaponX3 = "bullet3"
    case weaponX4 = "bullet4"
    case bomb = "bomb"
    
    var cost: Double {
        switch self {
        case .weaponX2: return 1.0
        case .weaponX3: return 1.5
        case .weaponX4: return 2.0
        case .bomb: return 1.5
        }
    }
    
    var weight: Int {
        switch self {
        case .weaponX2: return 40
        case .weaponX3: return 30
        case .weaponX4: return 20
        case .bomb: return 10
        }
    }
}

// MARK: - Power-Up Manager
@Observable
class PowerUpManager {
    // Current state
    var currentMode: WeaponMode = .single
    var expiryTime: Date?
    var isWeaponActive: Bool = false
    var lastBombTime: Date?
    
    // Spawn system
    private var budget: Double = 0.0
    private let dpm: Double = 6.0 // Drops per minute
    private var lastDropTime: Date = Date()
    private let globalCooldown: TimeInterval = 6.0
    private let bombCooldown: TimeInterval = 15.0
    
    // Context tracking
    private var killStreak: Int = 0
    private var lastKillTime: Date = Date()
    private var timeSincePickup: TimeInterval = 0
    private var lastPickupTime: Date = Date()
    private var pityTimer: TimeInterval = 0
    private var lastWeaponDrop: Date = Date()
    
    // State change notification
    private var _stateDidChange: Void = ()
    var stateDidChange: Void {
        get { _stateDidChange }
        set { _stateDidChange = newValue }
    }
    
    func update(deltaTime: TimeInterval, now: Date) {
        // Update budget
        budget += dpm * deltaTime / 60.0
        
        // Update context
        timeSincePickup = now.timeIntervalSince(lastPickupTime)
        pityTimer += deltaTime
        
        // Check weapon expiry
        tickExpiry(now: now)
        
        // Update kill streak
        if now.timeIntervalSince(lastKillTime) > 10.0 {
            killStreak = 0
        }
    }
    
    func onKill() {
        killStreak += 1
        lastKillTime = Date()
        
        // Streak bonus
        if killStreak >= 8 {
            budget += 0.2
        }
    }
    
    func onEliteKill() {
        budget += 2.0
    }
    
    func canSpawnPowerUp() -> Bool {
        let now = Date()
        
        // Check global cooldown
        guard now.timeIntervalSince(lastDropTime) >= globalCooldown else { return false }
        
        // Check budget
        guard budget >= 1.0 else { return false }
        
        return true
    }
    
    func selectPowerUpType() -> PowerUpType? {
        guard canSpawnPowerUp() else { return nil }
        
        let now = Date()
        var weights = PowerUpType.allCases.reduce(into: [PowerUpType: Int]()) { result, type in
            result[type] = type.weight
        }
        
        // Apply contextual modifiers
        if isWeaponActive {
            // Block weapon drops, only allow bombs
            weights[.weaponX2] = 0
            weights[.weaponX3] = 0
            weights[.weaponX4] = 0
        }
        
        // Bomb cooldown
        if let lastBomb = lastBombTime, now.timeIntervalSince(lastBomb) < bombCooldown {
            weights[.bomb] = 0
        }
        
        // Kill streak bonus
        if killStreak >= 8 {
            weights[.weaponX4] = (weights[.weaponX4] ?? 0) + 20
        }
        
        // Danger spike (simplified - could be enhanced with bullet counting)
        if timeSincePickup > 20.0 {
            weights[.bomb] = (weights[.bomb] ?? 0) + 15
        }
        
        // Pity timer
        if pityTimer > 30.0 && !isWeaponActive {
            // Auto-succeed for weapons
            if weights[.weaponX2]! > 0 || weights[.weaponX3]! > 0 || weights[.weaponX4]! > 0 {
                pityTimer = 0
                return selectRandomWeapon(from: weights)
            }
        }
        
        // Repeat penalty
        if now.timeIntervalSince(lastWeaponDrop) < 10.0 {
            weights[.weaponX2] = Int(Double(weights[.weaponX2] ?? 0) * 0.3)
            weights[.weaponX3] = Int(Double(weights[.weaponX3] ?? 0) * 0.3)
            weights[.weaponX4] = Int(Double(weights[.weaponX4] ?? 0) * 0.3)
        }
        
        // Weighted selection
        let totalWeight = weights.values.reduce(0, +)
        guard totalWeight > 0 else { return nil }
        
        let random = Int.random(in: 0..<totalWeight)
        var currentWeight = 0
        
        for (type, weight) in weights {
            currentWeight += weight
            if random < currentWeight {
                return type
            }
        }
        
        return nil
    }
    
    private func selectRandomWeapon(from weights: [PowerUpType: Int]) -> PowerUpType? {
        let weaponTypes = [PowerUpType.weaponX2, .weaponX3, .weaponX4]
        let availableWeapons = weaponTypes.filter { weights[$0] ?? 0 > 0 }
        return availableWeapons.randomElement()
    }
    
    func spawnPowerUp(_ type: PowerUpType) {
        budget -= type.cost
        lastDropTime = Date()
        
        if type != .bomb {
            lastWeaponDrop = Date()
        }
        
        stateDidChange = ()
    }
    
    func activateWeapon(_ mode: WeaponMode) {
        currentMode = mode
        isWeaponActive = true
        expiryTime = Date().addingTimeInterval(mode.duration)
        lastPickupTime = Date()
        timeSincePickup = 0
        
        stateDidChange = ()
    }
    
    func activateBomb() {
        lastBombTime = Date()
        lastPickupTime = Date()
        timeSincePickup = 0
        
        stateDidChange = ()
    }
    
    func tickExpiry(now: Date) {
        guard let expiry = expiryTime, isWeaponActive else { return }
        
        if now > expiry {
            currentMode = .single
            isWeaponActive = false
            expiryTime = nil
            stateDidChange = ()
        }
    }
    
    func reset() {
        currentMode = .single
        isWeaponActive = false
        expiryTime = nil
        budget = 0.0
        killStreak = 0
        timeSincePickup = 0
        pityTimer = 0
        lastPickupTime = Date()
        lastWeaponDrop = Date()
        lastBombTime = nil
        stateDidChange = ()
    }
}
