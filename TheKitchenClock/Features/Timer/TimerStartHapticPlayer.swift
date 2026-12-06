import CoreHaptics

@MainActor
final class TimerStartHapticPlayer {
    private static let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    private let pattern: CHHapticPattern?
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?

    init() {
        pattern = try? Self.makePattern()
    }

    func prepare() {
        guard Self.supportsHaptics, pattern != nil, engine == nil else {
            return
        }

        do {
            engine = try makeStartedEngine()
        } catch {
            engine = nil
        }
    }

    func play() {
        guard Self.supportsHaptics, let pattern else {
            return
        }

        do {
            let engine = try startedEngine()
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            self.player = player
        } catch {
            engine = nil
            player = nil
        }
    }

    private func startedEngine() throws -> CHHapticEngine {
        if let engine {
            try engine.start()
            return engine
        }

        let engine = try makeStartedEngine()
        self.engine = engine
        return engine
    }

    private func makeStartedEngine() throws -> CHHapticEngine {
        let engine = try CHHapticEngine()
        engine.isAutoShutdownEnabled = true
        try engine.start()
        return engine
    }

    private static func makePattern() throws -> CHHapticPattern {
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
            ],
            relativeTime: 0,
            duration: 0.5
        )

        return try CHHapticPattern(events: [event], parameters: [])
    }
}
