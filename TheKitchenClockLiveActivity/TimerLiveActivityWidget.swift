import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerLiveActivityAttributes.self) { context in
            if context.attributes.style == .splitFlap {
                FlapBurstClock(state: context.state, isExpanded: false)
            } else if context.attributes.style == .kitchenTimer {
                KitchenTimerFace(state: context.state)
            } else {
                TimerLiveActivityFace(state: context.state, isExpanded: false)
            }
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center, priority: 1) {
                    if context.attributes.style == .splitFlap {
                        FlapBurstClock(state: context.state, isExpanded: true)
                    } else {
                        TimerLiveActivityFace(state: context.state, isExpanded: true)
                            .containerShape(.rect(cornerRadius: 22))
                    }
                }
            } compactLeading: {
                if context.attributes.style == .splitFlap {
                    CompactSplitFlapClock(state: context.state, component: .hour)
                } else {
                    TimerLiveActivityProgressRing(state: context.state)
                        .accessibilityHidden(true)
                }
            } compactTrailing: {
                if context.attributes.style == .splitFlap {
                    CompactSplitFlapClock(state: context.state, component: .minute)
                } else {
                    CompactTimerCountdown(state: context.state)
                }
            } minimal: {
                if context.attributes.style == .splitFlap {
                    let state = context.state
                    let timing = SplitFlapTiming(start: state.startDate, deadline: state.deadline)
                    if timing.supportsAnimation || state.isFinished || state.deadline <= state.startDate {
                        VStack(spacing: 1) {
                            CompactSplitFlapClock(state: state, component: .hour, isMinimal: true)
                            CompactSplitFlapClock(state: state, component: .minute, isMinimal: true)
                        }
                    } else {
                        // Longer timers have no fixed-width digit pairs to crop.
                        SplitFlapDisplay(state: state, playback: nil)
                            .frame(idealWidth: 30, maxWidth: 30, idealHeight: 12, maxHeight: 12)
                    }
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

#Preview("Kitchen Timer", as: .content, using: TimerLiveActivityAttributes(sessionID: UUID(), style: .kitchenTimer)) {
    TimerLiveActivityWidget()
} contentStates: {
    // A ten-minute timer partway through the upper-left turn.
    TimerLiveActivityAttributes.ContentState(
        startDate: .now.addingTimeInterval(-67),
        deadline: .now.addingTimeInterval(533),
        isFinished: false
    )
    TimerLiveActivityAttributes.ContentState(
        startDate: .now.addingTimeInterval(-75),
        deadline: .now.addingTimeInterval(225),
        isFinished: false
    )
    TimerLiveActivityAttributes.ContentState(startDate: .now, deadline: .now, isFinished: true)
}
