import Foundation

/// The bitmap fonts map minute codes 100...700 to 10:00...00:00.
nonisolated struct SplitFlapTiming {
    private static let sourceFrameCount = 40
    private static let landingFrame = 30
    private static let framesPerSecond = 60.0
    private static let minute: TimeInterval = 60

    let deadline: Date
    private let minutes: TimeInterval
    private let frameStep: Int

    init(start: Date, deadline: Date, isExpanded: Bool = false) {
        self.deadline = deadline
        minutes = (deadline.timeIntervalSince(start) / Self.minute).rounded(.up)
        frameStep = isExpanded ? 2 : 1
    }

    var frameCount: Int {
        Self.sourceFrameCount / frameStep
    }

    // The Island holds each even pose for two source slots. Both presentations
    // reach pose 30 at the deadline and settle on pose 40.
    func artworkFrame(_ frame: Int) -> Int {
        frame * frameStep
    }

    var supportsAnimation: Bool {
        (1...600).contains(minutes)
    }

    var clockInterval: Range<Date> {
        deadline.addingTimeInterval(-700 * Self.minute)..<deadline
    }

    // Keep the same digit pair through the bounce. Advance the artwork
    // one second after the master, while the shutters are closed.
    var artworkInterval: Range<Date> {
        clockInterval.lowerBound.addingTimeInterval(1)..<deadline.addingTimeInterval(1)
    }

    func gateInterval(_ boundary: Int) -> Range<Date> {
        // A 90-second timer must flip after 30 seconds, then again at zero.
        let offset = Double(artworkFrame(boundary) - Self.landingFrame) / Self.framesPerSecond
        let end = deadline.addingTimeInterval(offset)
        return end.addingTimeInterval(-minutes * Self.minute)..<end
    }
}
