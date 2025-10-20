import Foundation

struct PhysicsCategory {
    static let none: UInt32         = 0
    static let player: UInt32       = 1 << 0
    static let playerBullet: UInt32 = 1 << 1
    static let enemy: UInt32        = 1 << 2
    static let enemyBullet: UInt32  = 1 << 3
    static let powerUp: UInt32      = 1 << 4
    static let pickup: UInt32       = 1 << 5
    static let bounds: UInt32       = 1 << 6
}


