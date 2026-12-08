import ActivityKit
import Foundation

nonisolated struct TimerLiveActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        let startDate: Date
        let deadline: Date
        let isFinished: Bool
    }

    let sessionID: UUID
    // Activities started before the style picker have no style field.
    let style: TimerLiveActivityStyle?

    init(sessionID: UUID, style: TimerLiveActivityStyle = .classic) {
        self.sessionID = sessionID
        self.style = style
    }
}
