import SwiftUI

struct TimerLiveActivityPerimeterPath {
    let pitch: CGFloat
    let placements: [(range: Range<Int>, center: CGPoint, angle: Angle)]

    init(frame: CGRect, cornerRadii: RectangleCornerRadii, segmentCount: Int, gap: CGFloat) {
        let points = Self.clockwisePoints(in: frame, cornerRadii: cornerRadii)
        var distances: [CGFloat] = [0]
        var length: CGFloat = 0

        for (start, end) in zip(points, points.dropFirst()) {
            length += hypot(end.x - start.x, end.y - start.y)
            distances.append(length)
        }

        pitch = length / CGFloat(segmentCount)
        guard pitch > gap else {
            placements = []
            return
        }

        // Bars whose centres fall on the same straight edge can share a single fill.
        var sections: [(range: Range<Int>, center: CGPoint, angle: Angle)] = []
        var firstIndex = 0
        for edge in 1..<points.count {
            let endIndex = Int((distances[edge] / pitch).rounded())
            guard endIndex > firstIndex else { continue }

            let distance = CGFloat(firstIndex + endIndex) * pitch / 2
            let start = points[edge - 1]
            let end = points[edge]
            let fraction = (distance - distances[edge - 1]) / (distances[edge] - distances[edge - 1])
            let dx = end.x - start.x
            let dy = end.y - start.y
            let center = CGPoint(x: start.x + dx * fraction, y: start.y + dy * fraction)
            sections.append((firstIndex..<endIndex, center, .radians(atan2(dy, dx))))
            firstIndex = endIndex
        }
        placements = sections
    }

    private static func clockwisePoints(in frame: CGRect, cornerRadii: RectangleCornerRadii) -> [CGPoint] {
        guard !frame.isEmpty else { return [] }

        let tolerance: CGFloat = 0.05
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
