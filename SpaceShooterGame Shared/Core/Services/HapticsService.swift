import Foundation
#if canImport(CoreHaptics)
import CoreHaptics
#endif
#if canImport(UIKit)
import UIKit
#endif

final class HapticsService {
    static let shared = HapticsService()
    private init() { prepare() }

    private var enabled: Bool = true

    #if canImport(CoreHaptics)
    private var engine: CHHapticEngine?
    #endif

    func setEnabled(_ enabled: Bool) { self.enabled = enabled }

    private func prepare() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do { engine = try CHHapticEngine(); try engine?.start() } catch { }
        #endif
    }

    func impactLight() { simpleImpact(style: .light) }
    func impactMedium() { simpleImpact(style: .medium) }
    func impactHeavy() { simpleImpact(style: .heavy) }

    func shotTick() {
        guard enabled else { return }
        #if canImport(CoreHaptics)
        let events = [CHHapticEvent(eventType: .hapticContinuous, parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.2), CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)], relativeTime: 0, duration: 0.03)]
        play(events: events)
        #else
        simpleImpact(style: .light)
        #endif
    }

    func bossPhasePunch() {
        guard enabled else { return }
        #if canImport(CoreHaptics)
        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0), CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)], relativeTime: 0),
            CHHapticEvent(eventType: .hapticContinuous, parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6), CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)], relativeTime: 0.02, duration: 0.12)
        ]
        play(events: events)
        #else
        simpleImpact(style: .heavy)
        #endif
    }

    #if canImport(CoreHaptics)
    private func play(events: [CHHapticEvent]) {
        guard enabled, let engine = engine else { return }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch { }
    }
    #endif

    private func simpleImpact(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        #if canImport(UIKit)
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        #endif
    }
}


