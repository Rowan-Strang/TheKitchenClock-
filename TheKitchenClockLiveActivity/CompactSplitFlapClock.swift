import SwiftUI
import WidgetKit

/// One pair of digits beside the camera or in the stacked minimal clock.
struct CompactSplitFlapClock: View {
    let state: TimerLiveActivityAttributes.ContentState
    let component: Calendar.Component
    var isMinimal = false

    @Environment(\.compactFlapsAreNarrow) private var isNarrow
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @ScaledMetric(relativeTo: .title2) private var preferredHeight: CGFloat = 24

    var body: some View {
        let timing = SplitFlapTiming(start: state.startDate, deadline: state.deadline, playback: .compact)
        let height: CGFloat = isMinimal ? 13 : (isNarrow ? 16 : min(preferredHeight, 27))
        let isHours = component == .hour
        Group {
            if state.isFinished || state.deadline <= state.startDate {
                Text(verbatim: "00")
                    .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "SplitFlap-Regular", fixedSize: height))
            } else if timing.supportsAnimation {
                // Crop after compositing so the blades and the base stay aligned.
                SplitFlapFace(
                    timing: timing,
                    height: height,
                    allowsAnimation: !isMinimal && (!isHours || timing.hoursCanChange)
                )
                .multilineTextAlignment(.center)
                .frame(width: height * 384 / 288, alignment: isHours ? .leading : .trailing)
                .clipped()
            } else if isHours {
                Image(systemName: "clock")
            } else {
                SplitFlapCountdown(state: state)
                    .font(.caption.monospacedDigit())
            }
        }
        .lineLimit(1)
        .contentTransition(.identity)
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .accessibilityRepresentation { SplitFlapCountdown(state: state) }
        .accessibilityHidden(isHours)
    }
}

private extension EnvironmentValues {
    var compactFlapsAreNarrow: Bool {
        if #available(iOS 27, *) {
            return isDynamicIslandLimitedInWidth
        }
        return false
    }
}
