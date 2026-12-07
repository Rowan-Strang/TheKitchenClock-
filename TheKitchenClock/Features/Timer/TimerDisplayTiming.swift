import SwiftUI

nonisolated enum TimerDisplayTiming {
    static let zeroHold: TimeInterval = 0.5

    static func format(start: Date, deadline: Date, showsHours: Bool = true) -> SystemFormatStyle.Timer {
        .timer(countingDownIn: start..<max(start, deadline.addingTimeInterval(-zeroHold)), showsHours: showsHours)
    }
}
