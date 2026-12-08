import Foundation

nonisolated enum TimerLiveActivityStyle: String, Codable, Sendable {
    case classic
    case splitFlap

    static let storageKey = "com.rowan.TheKitchenClock.liveActivityStyle"

    static func preference(in defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: storageKey).flatMap(Self.init(rawValue:)) ?? .classic
    }
}
