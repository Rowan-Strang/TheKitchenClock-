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
        let sweep = Self.step - Self.gap
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2 - Self.outerInset
        let start = -90 - sweep / 2

        return Path { path in
            path.addRelativeArc(center: center, radius: radius, startAngle: .degrees(start), delta: .degrees(sweep))
            path.addRelativeArc(
                center: center,
                radius: radius - thickness,
                startAngle: .degrees(start + sweep),
                delta: .degrees(-sweep)
            )
            path.closeSubpath()
        }
    }
}
