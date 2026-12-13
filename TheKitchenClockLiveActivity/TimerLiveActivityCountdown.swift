import SwiftUI

struct TimerLiveActivityCountdown: View {
    let state: TimerLiveActivityAttributes.ContentState
    let font: Font
    var weight: Font.Weight = .bold
    var minimumScaleFactor: CGFloat = 0.6

    var body: some View {
        Group {
            if state.isFinished {
                Text(Duration.zero, format: .time(pattern: .minuteSecond(padMinuteToLength: 1)))
            } else {
                Text(
                    .currentDate,
                    format: TimerDisplayTiming.format(start: state.startDate, deadline: state.deadline)
                )
            }
        }
        .font(font.monospacedDigit().weight(weight))
        .lineLimit(1)
        .minimumScaleFactor(minimumScaleFactor)
    }
}
