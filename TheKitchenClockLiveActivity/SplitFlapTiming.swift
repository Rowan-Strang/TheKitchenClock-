import Foundation

/// The bitmap fonts map minute codes 100...700 to 10:00...00:00.
nonisolated struct SplitFlapTiming {
    private static let minute: TimeInterval = 60

    let deadline: Date
    let clockInterval: Range<Date>
    private let minutes: TimeInterval
    private let playback: SplitFlapPlayback

    init(start: Date, deadline: Date, playback: SplitFlapPlayback = .lockScreen) {
        self.deadline = deadline
        clockInterval = deadline.addingTimeInterval(-700 * Self.minute)..<deadline
        minutes = (deadline.timeIntervalSince(start) / Self.minute).rounded(.up)
        self.playback = playback
    }

    var frameCount: Int {
        playback.poses.count - 1
    }

    var landingFrame: Int { playback.landingFrame }

    func artworkFrame(_ frame: Int) -> Int {
        playback.poses[frame]
    }

    var hoursCanChange: Bool {
        minutes >= 60
    }

    var supportsAnimation: Bool {
        (1...600).contains(minutes)
    }

    // Each hour cycle selects a different set of glyph substitutions in the same fonts.
    init(wallClockAt date: Date, calendar: Calendar, twelveHour: Bool) {
        let local = calendar.dateComponents([.hour, .minute], from: date)
        let midnightCode = twelveHour ? 3000 : 1000
        let elapsed = midnightCode + (local.hour ?? 0) * 60 + (local.minute ?? 0)
        let minuteStart = calendar.dateInterval(of: .minute, for: date)?.start ?? date
        let start = minuteStart.addingTimeInterval(-Double(elapsed) * Self.minute)
        minutes = Double(midnightCode + 1500)
        deadline = start.addingTimeInterval(minutes * Self.minute)
        clockInterval = start..<deadline
        playback = .lockScreen
    }

    // Keep the same digit pair through the bounce. Advance the artwork
    // one second after the master, while the shutters are closed.
    var artworkInterval: Range<Date> {
        clockInterval.lowerBound.addingTimeInterval(1)..<deadline.addingTimeInterval(1)
    }

    // The seconds provider anchors its gate timer on a whole minute.
    // Advance the artwork between the final hold (+250 ms) and the next flip (+500 ms).
    var secondsArtworkInterval: Range<Date> {
        let gates = gateInterval(landingFrame)
        return gates.lowerBound.addingTimeInterval(0.375)..<gates.upperBound.addingTimeInterval(0.375)
    }

    func gateInterval(_ boundary: Int) -> Range<Date> {
        // A 90-second timer must flip after 30 seconds, then again at zero.
        let offset = Double(boundary - playback.landingFrame) / playback.framesPerSecond
        let end = deadline.addingTimeInterval(offset)
        return end.addingTimeInterval(-minutes * Self.minute)..<end
    }
}
