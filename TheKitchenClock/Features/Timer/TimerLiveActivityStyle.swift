import Foundation

nonisolated enum TimerLiveActivityStyle: String, Codable, Sendable {
    case classic
    case splitFlap
    case kitchenTimer

    static let storageKey = "com.rowan.TheKitchenClock.liveActivityStyle"

    var supportsSeconds: Bool {
        self != .splitFlap
    }

    func configuredDuration(_ duration: Duration) -> Duration {
        if supportsSeconds {
            return duration
        }
        return .seconds(duration.components.seconds / 60 * 60)
    }

    static func preference(in defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: storageKey).flatMap(Self.init(rawValue:)) ?? .classic
    }
}
