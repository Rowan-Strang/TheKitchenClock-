import SwiftUI

struct TimerLiveActivityPerimeterPath {
    private static let tolerance: CGFloat = 0.05

    let barLength: CGFloat
    let placements: [(range: Range<Int>, center: CGPoint, angle: Angle, pitch: CGFloat)]
    let markers: [CGPoint]

    init(frame: CGRect, cornerRadii: RectangleCornerRadii, segmentCount: Int, gap: CGFloat) {
        let points = Self.clockwisePoints(in: frame, cornerRadii: cornerRadii)
        var distances: [CGFloat] = [0]
        var length: CGFloat = 0

        for (start, end) in zip(points, points.dropFirst()) {
            length += hypot(end.x - start.x, end.y - start.y)
            distances.append(length)
        }

        let edgeMidpoints = [
            CGPoint(x: frame.midX, y: frame.minY),
            CGPoint(x: frame.maxX, y: frame.midY),
            CGPoint(x: frame.midX, y: frame.maxY),
            CGPoint(x: frame.minX, y: frame.midY)
        ]
        let quarterBoundaries = [CGFloat.zero] + edgeMidpoints.dropFirst().compactMap { midpoint in
            Self.distance(to: midpoint, along: points, distances: distances)
        } + [length]
        let segmentsPerQuarter = segmentCount / edgeMidpoints.count
        let quarterRanges = zip(quarterBoundaries, quarterBoundaries.dropFirst())
        let pitches = quarterRanges.map { ($1 - $0) / CGFloat(segmentsPerQuarter) }
        guard pitches.count == edgeMidpoints.count, let smallestPitch = pitches.min(), smallestPitch > gap else {
            barLength = 0
            placements = []
            markers = []
            return
        }

        barLength = smallestPitch - gap
        markers = edgeMidpoints
        var sections: [(range: Range<Int>, center: CGPoint, angle: Angle, pitch: CGFloat)] = []
        for (quarter, pitch) in pitches.enumerated() {
            let quarterStart = quarterBoundaries[quarter]
            let baseIndex = quarter * segmentsPerQuarter

            // The first position in each quarter is the dot at the side's midpoint.
            var firstIndex = 1
            for edge in 1..<points.count {
                let endIndex = min(segmentsPerQuarter, Int(floor((distances[edge] - quarterStart) / pitch)) + 1)
                guard endIndex > firstIndex else { continue }

                // Bars on the same straight edge share one fill.
                let distance = quarterStart + CGFloat(firstIndex + endIndex - 1) * pitch / 2
                let start = points[edge - 1]
                let end = points[edge]
                let fraction = (distance - distances[edge - 1]) / (distances[edge] - distances[edge - 1])
                let dx = end.x - start.x
                let dy = end.y - start.y
                let center = CGPoint(x: start.x + dx * fraction, y: start.y + dy * fraction)
                let range = (baseIndex + firstIndex)..<(baseIndex + endIndex)
                sections.append((range, center, .radians(atan2(dy, dx)), pitch))
                firstIndex = endIndex

                if firstIndex == segmentsPerQuarter { break }
            }
        }
        placements = sections
    }

    private static func distance(to midpoint: CGPoint, along points: [CGPoint], distances: [CGFloat]) -> CGFloat? {
        for (index, (start, end)) in zip(points, points.dropFirst()).enumerated() {
            let onVerticalEdge = abs(start.x - midpoint.x) < tolerance && abs(end.x - midpoint.x) < tolerance
                && (min(start.y, end.y)...max(start.y, end.y)).contains(midpoint.y)
            let onHorizontalEdge = abs(start.y - midpoint.y) < tolerance && abs(end.y - midpoint.y) < tolerance
                && (min(start.x, end.x)...max(start.x, end.x)).contains(midpoint.x)
            if onVerticalEdge || onHorizontalEdge {
                return distances[index] + hypot(midpoint.x - start.x, midpoint.y - start.y)
            }
        }
        return nil
    }

    private static func clockwisePoints(in frame: CGRect, cornerRadii: RectangleCornerRadii) -> [CGPoint] {
        guard !frame.isEmpty else { return [] }

        let roundedRect = Path(roundedRect: frame, cornerRadii: cornerRadii)
        let outline = Path(roundedRect.cgPath.flattened(threshold: tolerance))
        var points: [CGPoint] = []
        outline.forEach { element in
            switch element {
            case let .move(to: point), let .line(to: point):
                points.append(point)
            default:
                break
            }
        }

        // Start at the middle of the top edge regardless of the path's original starting point or direction.
        let topCenter = CGPoint(x: frame.midX, y: frame.minY)
        guard let topEdge = points.indices.first(where: { index in
            let start = points[index]
            let end = points[(index + 1) % points.count]
            return abs(start.y - topCenter.y) < tolerance && abs(end.y - topCenter.y) < tolerance
                && min(start.x, end.x) <= topCenter.x && topCenter.x <= max(start.x, end.x)
        }) else {
            return []
        }

        let next = (topEdge + 1) % points.count
        if points[topEdge].x < points[next].x {
            return [topCenter] + points[next...] + points[..<next] + [topCenter]
        }

        return [topCenter] + points[...topEdge].reversed() + points[(topEdge + 1)...].reversed() + [topCenter]
    }
}
