import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerLiveActivityAttributes.self) { context in
            let height: CGFloat = 160

            TimerLiveActivityCountdown(state: context.state, font: .largeTitle.scaled(by: 2.5).bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .overlay {
                    TimerLiveActivityPerimeter(state: context.state, height: height)
                }
                .activityBackgroundTint(.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    TimerLiveActivityCountdown(state: context.state, font: .title)
                        .frame(maxWidth: .infinity)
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
