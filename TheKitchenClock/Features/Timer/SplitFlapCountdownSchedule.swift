import SwiftUI

struct SplitFlapCountdownSchedule: TimelineSchedule {
    let deadline: Date
    let animates: Bool

    private static let playback = SplitFlapPlayback.lockScreen
    static let frameInterval = 1 / playback.framesPerSecond
    private static let burstDuration = Double(playback.poses.count - 1) * frameInterval

    func entries(from startDate: Date, mode: Mode) -> AnySequence<Date> {
        let minutes = Self.remainingMinutes(until: deadline, at: startDate)
        let usesFrames = animates && mode == .normal
        let updates = (0..<minutes).lazy.flatMap { offset in
            let boundary = boundary(afterShowing: minutes - offset)
            return usesFrames ? [boundary - Self.burstDuration, boundary] : [boundary]
        }
        .filter { $0 > startDate }

        return AnySequence([AnySequence(CollectionOfOne(startDate)), AnySequence(updates)].joined())
    }

    static func remainingMinutes(until deadline: Date, at date: Date) -> Int {
        let minutes = (max(0, deadline.timeIntervalSince(date)) / 60).rounded(.up)
        return Int(min(minutes, 99 * 60 + 59))
    }

    func pose(at date: Date) -> (minutes: Int, frame: Int?) {
        let minutes = Self.remainingMinutes(until: deadline, at: date)
        guard animates, minutes > 0 else {
            return (minutes, nil)
        }

        // Seat the last frame at the boundary, including when the timer finishes or repeats.
        let burstStart = boundary(afterShowing: minutes) - Self.burstDuration
        guard date >= burstStart else {
            return (minutes, nil)
        }

        let slot = Int(date.timeIntervalSince(burstStart) / Self.frameInterval)
        let frame = min(slot + 1, Self.playback.poses.count - 1)
        return (minutes, Self.playback.poses[frame])
    }

    private func boundary(afterShowing minutes: Int) -> Date {
        deadline.addingTimeInterval(-Double(minutes - 1) * 60)
    }
}
