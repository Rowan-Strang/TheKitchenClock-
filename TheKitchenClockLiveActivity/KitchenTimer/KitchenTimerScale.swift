import Foundation

/// A fixed scale for the original countdown, even if the system redraws it halfway through.
nonisolated struct KitchenTimerScale {
    let secondsPerUnit: Int
    let labelStep: Int
    let ticksPerLabel: Int
    let tickCount: Int
    let turnDuration: TimeInterval

    init(duration: TimeInterval) {
        let seconds = max(1, Int(duration.rounded()))
        // Switch units once there are at least three of the larger unit to show.
        secondsPerUnit = seconds >= 10_800 ? 3_600 : (seconds >= 180 ? 60 : 1)
        let units = seconds / secondsPerUnit

        // Use the next graduation even for exact multiples, leaving space before zero.
        // Each band yields at most twelve numerals and at least 3/4 of a turn.
        switch units {
        case ..<12: labelStep = 1
        case ..<60: labelStep = 5
        case ..<120: labelStep = 10
        default: labelStep = 15
        }

        if seconds < 3 {
            // Leave a fractional gap after the final whole second.
            turnDuration = Double(seconds) * 1.25
            tickCount = 100
            ticksPerLabel = 80 / seconds
        } else {
            let labelCount = units / labelStep + 1
            turnDuration = Double(labelCount * labelStep * secondsPerUnit)
            ticksPerLabel = labelCount <= 4 ? 30 : (labelCount <= 6 ? 20 : 10)
            tickCount = labelCount * ticksPerLabel
        }
    }

    func label(at tick: Int) -> Int? {
        tick.isMultiple(of: ticksPerLabel) ? tick / ticksPerLabel * labelStep : nil
    }

    /// Only the hand starts early. The numeric countdown and alarm keep their real dates.
    func handInterval(endingAt deadline: Date) -> ClosedRange<Date> {
        deadline.addingTimeInterval(-turnDuration)...deadline
    }
}
