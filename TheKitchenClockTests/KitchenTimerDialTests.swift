import CoreGraphics
import Foundation
import Testing
@testable import TheKitchenClock

struct KitchenTimerDialTests {
    nonisolated private static let examples: [(Int, Int, Int, Int)] = [
        (30, 35, 5, 1), (45, 50, 5, 1), (60, 70, 10, 1), (90, 100, 10, 1),
        (12 * 60, 15, 5, 60), (25 * 60, 30, 5, 60), (55 * 60, 60, 5, 60),
        (25 * 60 + 17, 30, 5, 60), (5 * 3_600, 6, 1, 3_600)
    ]

    @Test(arguments: examples)
    func handMeetsEachPrintedNumber(seconds: Int, fullTurn: Int, step: Int, unit: Int) {
        let deadline = Date(timeIntervalSinceReferenceDate: 500_000.25)
        let scale = KitchenTimerScale(duration: Double(seconds))
        let interval = scale.handInterval(endingAt: deadline)
        #expect(interval.upperBound == deadline)
        #expect(interval.lowerBound == deadline.addingTimeInterval(-Double(fullTurn * unit)))
        let ticks = 0..<scale.tickCount
        #expect(ticks.compactMap(scale.label) == Array(stride(from: 0, to: fullTurn, by: step)))
        for tick in ticks {
            guard let label = scale.label(at: tick) else { continue }
            let remaining = scale.turnDuration * Double(tick) / Double(scale.tickCount)
            #expect(remaining == Double(label * unit))
        }
    }

    @Test func everySupportedDurationStartsInTheUpperLeftQuarter() {
        for seconds in 1...359_999 {
            let scale = KitchenTimerScale(duration: Double(seconds))
            let fraction = Double(seconds) / scale.turnDuration
            if !(0.75..<1).contains(fraction) {
                Issue.record("Unexpected starting fraction \(fraction) for \(seconds) seconds")
                return
            }
        }
    }

    @Test(arguments: [320, 366, 394, 440])
    func dialRunsAnticlockwiseFromNoonToNoon(width: CGFloat) {
        let dial = KitchenTimerDial(size: CGSize(width: width, height: 160))
        let points = [
            CGPoint(x: width / 2, y: dial.inset),
            CGPoint(x: dial.inset, y: 80),
            CGPoint(x: width / 2, y: 160 - dial.inset),
            CGPoint(x: width - dial.inset, y: 80),
            CGPoint(x: width / 2, y: dial.inset)
        ]
        for (index, expected) in points.enumerated() {
            let fractionRemaining = 1 - CGFloat(index) / 4
            let position = dial.position(at: fractionRemaining * dial.length)
            #expect(abs(position.point.x - expected.x) < 0.001)
            #expect(abs(position.point.y - expected.y) < 0.001)
            #expect(abs(position.angle.degrees - Double(fractionRemaining) * 360) < 0.001)
        }
    }

    @Test func handRunsCoverTheWholeScaleWithoutGaps() {
        let dial = KitchenTimerDial(size: CGSize(width: 367, height: 160))
        let runs = dial.runs
        #expect(runs.first?.lowerBound == 0)
        #expect(runs.last?.upperBound == dial.length)
        for (current, next) in zip(runs, runs.dropFirst()) {
            #expect(current.upperBound == next.lowerBound)
        }
        for run in runs {
            let from = dial.position(at: run.lowerBound)
            let to = dial.position(at: run.upperBound)
            let chord = hypot(from.point.x - to.point.x, from.point.y - to.point.y)
            #expect(abs(chord - (run.upperBound - run.lowerBound)) < 0.05)
            #expect(to.angle.degrees >= from.angle.degrees)
        }
    }

    @Test(arguments: [320, 366, 394, 440])
    func handPivotsAroundTheTipInEighteenDegreeSteps(width: CGFloat) {
        let dial = KitchenTimerDial(size: CGSize(width: width, height: 160))
        let tracks = dial.runs.map { dial.handTrack(for: $0) }
        let turns = tracks.map { Int($0.angle.degrees.rounded()) }.filter { !$0.isMultiple(of: 90) }
        let expected = (0..<4).flatMap { corner in
            [9, 27, 45, 63, 81].map { corner * 90 + $0 }
        }
        #expect(turns == expected)

        for (run, track) in zip(dial.runs, tracks) {
            let span = run.upperBound - run.lowerBound
            for fraction: CGFloat in [0, 0.25, 0.5, 0.75, 1] {
                let distance = run.lowerBound + span * fraction
                let ideal = dial.position(at: distance, outward: KitchenTimerDial.handLength / 2).point
                let offset = (fraction - 0.5) * track.travel
                let x = track.tipMidpoint.x + offset * cos(track.angle.radians)
                let y = track.tipMidpoint.y + offset * sin(track.angle.radians)
                // Both tracks must land on the exact same tip at a handoff.
                let tolerance = fraction == 0 || fraction == 1 ? 0.001 : 0.4
                #expect(hypot(x - ideal.x, y - ideal.y) < tolerance)
            }
        }
    }

    @Test(arguments: [1, 30, 600, 359_999])
    func handSwitchesTracksAtTheSameInstant(seconds: Int) {
        let dial = KitchenTimerDial(size: CGSize(width: 366, height: 160))
        let scale = KitchenTimerScale(duration: Double(seconds))
        let deadline = Date(timeIntervalSinceReferenceDate: 800_000_000.25)
        let turn = scale.handInterval(endingAt: deadline)
        var nextStart = turn.lowerBound
        for run in dial.runs.reversed() {
            let active = dial.handInterval(for: run, in: turn)
            #expect(active.lowerBound == nextStart)
            let duration = active.upperBound.timeIntervalSince(active.lowerBound)
            let expected = scale.turnDuration * (run.upperBound - run.lowerBound) / dial.length
            #expect(abs(duration - expected) < 0.000001)
            nextStart = active.upperBound
        }
        #expect(nextStart == deadline)
    }

    @Test(arguments: [320, 370, 440], [32, 42])
    func rimMarksPointThroughTheirNumeralsAndClearTheRecess(width: CGFloat, cornerRadius: CGFloat) {
        let size = CGSize(width: width, height: 160)
        let dial = KitchenTimerDial(size: size, cornerRadius: cornerRadius)
        let rim = CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4)
        let pitch = dial.length / 120
        for index in 0..<120 {
            let distance = CGFloat(index) * pitch
            let hand = dial.position(at: distance)
            let tick = dial.scalePosition(at: distance, insetFromEdge: dial.tickInset)
            let label = dial.scalePosition(at: distance, insetFromEdge: dial.numeralInset)
            #expect(rim.contains(tick.point))
            #expect((1...3).contains(dial.tickSubdivisions(from: distance, pitch: pitch)))
            let tangent = CGVector(dx: cos(hand.angle.radians), dy: sin(hand.angle.radians))
            for point in [tick.point, label.point] {
                let dx = point.x - hand.point.x
                let dy = point.y - hand.point.y
                #expect(abs(dx * tangent.dx + dy * tangent.dy) < 0.001)
                #expect(dx * tangent.dy - dy * tangent.dx > KitchenTimerDial.handLength / 2)
            }
            let margin = -KitchenTimerDial.handLength / 2
            #expect(!dial.readout.insetBy(dx: margin, dy: margin).contains(hand.point))
        }
    }
}
