import SwiftUI
import WidgetKit

/// Each side of the camera shows two digits of the same minute-aligned face.
struct CompactSplitFlapClock: View {
    let state: TimerLiveActivityAttributes.ContentState
    let component: Calendar.Component

    @Environment(\.compactFlapsAreNarrow) private var isNarrow
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @ScaledMetric(relativeTo: .title2) private var preferredHeight: CGFloat = 24

    var body: some View {
        let timing = SplitFlapTiming(start: state.startDate, deadline: state.deadline)
        let height = isNarrow ? 16 : min(preferredHeight, 27)
        let isHours = component == .hour
        Group {
            if state.isFinished || state.deadline <= state.startDate {
                Text(verbatim: "00")
                    .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "SplitFlap-Regular", fixedSize: height))
            } else if timing.supportsAnimation {
                // The 840-unit face has two 384-unit pairs around a 72-unit colon.
                Text(.currentDate, format: .timer(
                    countingUpIn: timing.clockInterval,
                    showsHours: false,
                    maxPrecision: .seconds(60)
                ))
                .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "FlapBurst-Regular", fixedSize: height))
                .multilineTextAlignment(.center)
                .frame(width: height * 840 / 288, height: height)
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
