import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerLiveActivityAttributes.self) { context in
            TimerLiveActivityFace(state: context.state, isExpanded: false)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center, priority: 1) {
                    TimerLiveActivityFace(state: context.state, isExpanded: true)
                        .containerShape(.rect(cornerRadius: 22))
                }
            } compactLeading: {
                TimerLiveActivityProgressRing(state: context.state)
                    .accessibilityHidden(true)
            } compactTrailing: {
                CompactTimerCountdown(state: context.state)
            } minimal: {
                TimerLiveActivityProgressRing(state: context.state)
            }
        }
        .supplementalActivityFamilies([.small])
    }
}

#Preview("Timer", as: .content, using: TimerLiveActivityAttributes(sessionID: UUID())) {
    TimerLiveActivityWidget()
} contentStates: {
    TimerLiveActivityAttributes.ContentState(
        startDate: .now.addingTimeInterval(-90),
        deadline: .now.addingTimeInterval(150),
        isFinished: false
    )
    TimerLiveActivityAttributes.ContentState(startDate: .now, deadline: .now, isFinished: true)
}
