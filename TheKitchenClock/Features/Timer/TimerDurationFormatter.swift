import Foundation

enum TimerDurationFormatter {
    static func string(for duration: Duration, showsSeconds: Bool = true) -> String {
        if !showsSeconds {
            return duration.formatted(.time(pattern: .hourMinute(padHourToLength: 2, roundSeconds: .down)))
        }

        let totalSeconds = max(duration.components.seconds, 0)
        let pattern: Duration.TimeFormatStyle.Pattern = totalSeconds >= 3_600
            ? .hourMinuteSecond(padHourToLength: 1)
            : .minuteSecond(padMinuteToLength: 1)
        return Duration.seconds(totalSeconds).formatted(.time(pattern: pattern))
    }
}
