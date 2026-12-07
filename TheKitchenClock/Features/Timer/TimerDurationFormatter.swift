import Foundation

enum TimerDurationFormatter {
    static func string(for duration: Duration) -> String {
        let totalSeconds = max(duration.components.seconds, 0)
        let pattern: Duration.TimeFormatStyle.Pattern = totalSeconds >= 3_600
            ? .hourMinuteSecond(padHourToLength: 1)
            : .minuteSecond(padMinuteToLength: 1)
        return Duration.seconds(totalSeconds).formatted(.time(pattern: pattern))
    }
}
