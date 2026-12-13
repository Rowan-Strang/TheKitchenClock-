import SwiftUI

/// The full HH:MM face, with optional flip layers for presentations that animate.
struct SplitFlapDisplay: View {
    let state: TimerLiveActivityAttributes.ContentState
    let playback: SplitFlapPlayback?

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        let timing = SplitFlapTiming(
            start: state.startDate,
            deadline: state.deadline,
            playback: playback ?? .lockScreen
        )
        GeometryReader { proxy in
            // Four 192 × 288 flaps plus a 72 × 288 colon.
            let height = min(proxy.size.height, proxy.size.width * 288 / 840)
            Group {
                if state.isFinished || !timing.supportsAnimation {
                    // The ordinary bitmap font also covers the app's longer timers.
                    SplitFlapCountdown(state: state)
                        .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "SplitFlap-Regular", fixedSize: height))
                        .minimumScaleFactor(0.5)
                } else {
                    SplitFlapFace(
                        timing: timing,
                        height: height,
                        allowsAnimation: playback != nil
                    )
                }
            }
            .contentTransition(.identity)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .accessibilityRepresentation { SplitFlapCountdown(state: state) }
    }
}
