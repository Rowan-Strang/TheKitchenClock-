import SwiftUI

nonisolated struct TimerLiveActivityRingSegments: Shape {
    static let count = 8
    static let step = 360.0 / Double(count)

    private static let outerInset: CGFloat = 0.5
    private static let gap = 10.0
    private let thickness: CGFloat = 3

    static func trackWidth(for diameter: CGFloat) -> CGFloat {
        let radius = diameter / 2 - outerInset
        return 2 * radius * sin(.pi / CGFloat(count))
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let capRadius = thickness / 2
        let radius = min(rect.width, rect.height) / 2 - Self.outerInset - capRadius
        guard radius > capRadius else { return Path() }

        // Leave room for the round caps so the gap between segments stays visible.
        let capAngle = Angle.radians(asin(Double(capRadius / radius)))
        let sweep = Self.step - Self.gap - 2 * capAngle.degrees
        guard sweep > 0 else { return Path() }

        let arc = Path { path in
            path.addRelativeArc(
                center: center,
                radius: radius,
                startAngle: .degrees(-90 - sweep / 2),
                delta: .degrees(sweep)
            )
        }
        return arc.strokedPath(StrokeStyle(lineWidth: thickness, lineCap: .round))
    }
}
