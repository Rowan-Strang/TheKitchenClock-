import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerLiveActivityAttributes.self) { context in
            if context.attributes.style == .splitFlap {
                FlapBurstClock(state: context.state)
            } else {
                TimerLiveActivityFace(state: context.state, isExpanded: false)
            }
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center, priority: 1) {
                    if context.attributes.style == .splitFlap {
                        SplitFlapCountdown(state: context.state)
                            .font(.title.monospacedDigit())
                    } else {
                        TimerLiveActivityFace(state: context.state, isExpanded: true)
                            .containerShape(.rect(cornerRadius: 22))
                    }
                }
            } compactLeading: {
                if context.attributes.style == .splitFlap {
                    Image(systemName: "clock")
                        .accessibilityHidden(true)
                } else {
                    TimerLiveActivityProgressRing(state: context.state)
                        .accessibilityHidden(true)
                }
            } compactTrailing: {
                if context.attributes.style == .splitFlap {
                    SplitFlapCountdown(state: context.state)
                        .font(.caption.monospacedDigit())
                } else {
                    CompactTimerCountdown(state: context.state)
                }
            } minimal: {
                if context.attributes.style == .splitFlap {
                    Image(systemName: "clock")
                        .accessibilityLabel("Timer")
                } else {
                    TimerLiveActivityProgressRing(state: context.state)
                }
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
