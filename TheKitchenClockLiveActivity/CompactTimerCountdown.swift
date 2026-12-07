import SwiftUI

struct CompactTimerCountdown: View {
    let state: TimerLiveActivityAttributes.ContentState
    @Environment(\.locale) private var locale

    var body: some View {
        let seconds = state.deadline.timeIntervalSince(state.startDate)
        let showsHours = seconds.rounded(.up) >= 3_600
        let pattern: Duration.TimeFormatStyle.Pattern = showsHours
            ? .hourMinuteSecond(padHourToLength: 1)
            : .minuteSecond(padMinuteToLength: 1)
        let fullWidthSample = Duration.seconds(seconds.rounded(.up)).formatted(.time(pattern: pattern).locale(locale))
        let timerText = state.isFinished
            ? Text(Duration.zero, format: .time(pattern: .minuteSecond(padMinuteToLength: 1)))
            : Text(
                .currentDate,
                format: TimerDisplayTiming.format(start: state.startDate, deadline: state.deadline, showsHours: showsHours)
            )
        let countdown = timerText.modifier(CountdownBevel(scale: 1.0 / 3))

        Group {
            if let digits = Self.secondsDigitCount(for: seconds) {
                let visibleWidthSample = 0.formatted(.number.precision(.integerLength(digits)).locale(locale))

                CountdownSecondsLayout {
                    Text(verbatim: fullWidthSample)
                        .hidden()
                        .accessibilityHidden(true)
                    Text(verbatim: visibleWidthSample)
                        .hidden()
                        .accessibilityHidden(true)
                    countdown
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .fixedSize()
                .clipped()
            } else {
                Text(verbatim: fullWidthSample)
                    .frame(maxWidth: 52)
                    .fixedSize()
                    .hidden()
                    .accessibilityHidden(true)
                    .overlay(alignment: .trailing) {
                        countdown
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .minimumScaleFactor(0.6)
                    }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .font(.system(.caption, design: .rounded).monospacedDigit().bold())
        .lineLimit(1)
    }

    nonisolated static func secondsDigitCount(for duration: TimeInterval) -> Int? {
        switch duration.rounded(.up) {
        case ..<10: 1
        case ..<60: 2
        default: nil
        }
    }
}
