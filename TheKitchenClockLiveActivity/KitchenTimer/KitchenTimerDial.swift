import SwiftUI

/// Measure the dial clockwise from noon. The countdown traverses it in reverse.
nonisolated struct KitchenTimerDial {
    static let handLength: CGFloat = 13
    static let handWidth: CGFloat = 15

    let size: CGSize
    let cornerRadius: CGFloat
    let inset: CGFloat = 38
    private let radius: CGFloat = 23
    let tickInset: CGFloat = 6.5
    let numeralInset: CGFloat = 23

    init(size: CGSize, cornerRadius: CGFloat = 32) {
        self.size = size
        self.cornerRadius = min(size.height / 2, max(12, cornerRadius))
    }

    var readout: CGRect {
        let clearance = inset + Self.handLength / 2 + 4
        return CGRect(origin: .zero, size: size).insetBy(dx: clearance + radius, dy: clearance)
    }

    private var horizontal: CGFloat { max(0, size.width / 2 - inset - radius) }
    private var vertical: CGFloat { max(0, size.height / 2 - inset - radius) }
    private var arc: CGFloat { .pi / 2 * radius }
    private var quarter: CGFloat { horizontal + arc + vertical }
    var length: CGFloat { 4 * quarter }

    /// The same normals align the tick marks, upright numbers and the moving hand.
    func position(at distance: CGFloat, outward: CGFloat = 0) -> (point: CGPoint, angle: Angle) {
        let left = distance > 2 * quarter
        let bottom = distance > quarter && distance < 3 * quarter
        let offset = distance.truncatingRemainder(dividingBy: 2 * quarter)
        let s = min(offset, 2 * quarter - offset)
        let radians = min(.pi / 2, max(0, (s - horizontal) / radius))
        let x = min(s, horizontal) + (radius + outward) * sin(radians)
        let y = min(quarter - s, vertical) + (radius + outward) * cos(radians)
        let point = CGPoint(x: size.width / 2 + (left ? -x : x), y: size.height / 2 + (bottom ? y : -y))
        let angle = bottom ? .pi - radians : radians
        return (point, .radians(left ? 2 * .pi - angle : angle))
    }

    /// Extend the hand's normal to meet the tighter corners of the case.
    func scalePosition(at distance: CGFloat, insetFromEdge: CGFloat) -> (point: CGPoint, angle: Angle) {
        let angle = position(at: distance).angle.radians
        // Ease from zero on the flats to the difference between the two
        // diagonal radii. Continuous corners are a little wider than an arc.
        let difference = inset + radius - (cornerRadius + 4)
        let correction = difference * (sqrt(2) - 1) * pow(sin(2 * angle), 2)
        return position(at: distance, outward: inset - insetFromEdge + correction)
    }

    /// The same time interval spans a longer distance on the outside of a bend.
    /// Subdivide only those gaps, keeping the primary marks on the hand's normals.
    func tickSubdivisions(from distance: CGFloat, pitch: CGFloat) -> Int {
        let start = scalePosition(at: distance, insetFromEdge: tickInset).point
        let end = scalePosition(at: min(length, distance + pitch), insetFromEdge: tickInset).point
        let span = hypot(end.x - start.x, end.y - start.y)
        return max(1, Int((span / pitch).rounded()))
    }

    /// Five runs per corner put the hand at 9°, 27°, 45°, 63° and 81° from the flat.
    var runs: [ClosedRange<CGFloat>] {
        let bends = 5
        let corner = (0...bends).map { horizontal + arc * CGFloat($0) / CGFloat(bends) }
        let half = [CGFloat.zero] + corner + corner.reversed().map { 2 * quarter - $0 } + [2 * quarter]
        let stops = half + half.dropFirst().map { $0 + 2 * quarter }
        return zip(stops, stops.dropFirst()).compactMap { start, end in
            end > start ? start...end : nil
        }
    }

    /// The tip travels along a chord. Adjacent chords share an endpoint, so
    /// changing the hand's angle pivots the base around a stationary tip.
    func handTrack(for run: ClosedRange<CGFloat>) -> (tipMidpoint: CGPoint, angle: Angle, travel: CGFloat) {
        let reach = Self.handLength / 2
        let start = position(at: run.lowerBound, outward: reach).point
        let end = position(at: run.upperBound, outward: reach).point
        let midpoint = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
        let angle = position(at: (run.lowerBound + run.upperBound) / 2).angle
        return (midpoint, angle, hypot(end.x - start.x, end.y - start.y))
    }

    /// The countdown enters each run at its higher distance and leaves at its lower one.
    func handInterval(for run: ClosedRange<CGFloat>, in turn: ClosedRange<Date>) -> ClosedRange<Date> {
        let duration = turn.upperBound.timeIntervalSince(turn.lowerBound)
        func date(at distance: CGFloat) -> Date {
            turn.upperBound.addingTimeInterval(-duration * (distance / length))
        }
        return date(at: run.upperBound)...date(at: run.lowerBound)
    }
}
