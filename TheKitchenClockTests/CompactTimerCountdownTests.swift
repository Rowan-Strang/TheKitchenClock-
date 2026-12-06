import Foundation
import Testing

struct CompactTimerCountdownTests {
    @Test(arguments: [
        (1.0, 1),
        (9.0, 1),
        (9.5, 2),
        (20.0, 2),
        (59.0, 2),
        (59.5, nil),
        (120.0, nil),
        (3_600.0, nil),
    ] as [(TimeInterval, Int?)])
    func secondsWidthDependsOnTheStartingDuration(duration: TimeInterval, expected: Int?) {
        #expect(CompactTimerCountdown.secondsDigitCount(for: duration) == expected)
    }
}
