import ActivityKit
import Foundation

@MainActor
struct AirplaneLiveActivityLauncher {
    func start(
        style: AirplaneLiveActivityAttributes.ContentState.ClockStyle,
        comparison: AirplaneLiveActivityAttributes.ContentState.Comparison?
    ) async throws -> String {
        let previousIDs = Set(Activity<AirplaneLiveActivityAttributes>.activities.map(\.id))
        let logger = AirplaneLiveActivityAttributes.logger
        let state = AirplaneLiveActivityAttributes.ContentState(
            start: .now,
            fontTestDuration: comparison == nil ? 8 * 3_600 : 120,
            comparison: comparison,
            clockStyle: comparison == nil ? style : nil
        )
        let test = state.testName
        logger.notice("Requesting \(test, privacy: .public) with \(previousIDs.count, privacy: .public) existing airplane activities")

        let activity = try Activity.request(
            attributes: AirplaneLiveActivityAttributes(),
            content: ActivityContent(state: state, staleDate: nil),
            pushType: nil
        )
        logger.notice("ActivityKit accepted \(test, privacy: .public) activity \(activity.id, privacy: .public)")
        await Self.endTests(ids: previousIDs)
        return activity.id
    }

    func endExpiredTests() async {
        let now = Date.now
        let expiredIDs = Activity<AirplaneLiveActivityAttributes>.activities.compactMap { activity in
            activity.content.state.end <= now ? activity.id : nil
        }
        await Self.endTests(ids: Set(expiredIDs))
    }

    @concurrent
    private static func endTests(ids: Set<String>) async {
        for activity in Activity<AirplaneLiveActivityAttributes>.activities where ids.contains(activity.id) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
