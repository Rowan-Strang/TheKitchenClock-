import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerLiveActivityAttributes.self) { context in
            TimerLiveActivityFace(state: context.state, isExpanded: false)
                .activityBackgroundTint(.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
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
    }
}
