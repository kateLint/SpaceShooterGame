import Foundation

final class HealthSystem {
    private(set) var hp: Int
    private(set) var maxHP: Int
    private(set) var hasShield: Bool = false

    init(maxHP: Int) {
        self.maxHP = max(1, maxHP)
        self.hp = self.maxHP
    }

    func addShield() { hasShield = true }

    func heal(_ amount: Int) { hp = min(maxHP, hp + max(0, amount)) }

    // Returns true if damage was applied (visual feedback), false if ignored by shield
    @discardableResult
    func applyDamage(_ amount: Int) -> Bool {
        if hasShield {
            hasShield = false
            return false
        }
        hp = max(0, hp - max(0, amount))
        return true
    }

    var isDead: Bool { hp <= 0 }
}


