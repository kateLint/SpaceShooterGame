import Foundation

final class ComboSystem {
    private(set) var value: Double = 1.0
    var increment: Double = 0.1
    var decayPerSecond: Double = 0.1
    var maxValue: Double = 5.0
    var window: TimeInterval = 1.5
    private var lastEvent: TimeInterval = 0

    func onKill(now: TimeInterval) {
        if now - lastEvent <= window {
            value = min(value + increment, maxValue)
        }
        lastEvent = now
    }

    func update(now: TimeInterval) {
        let dt = now - lastEvent
        if dt > window {
            value = max(1.0, value - decayPerSecond * dt)
        }
    }
}


