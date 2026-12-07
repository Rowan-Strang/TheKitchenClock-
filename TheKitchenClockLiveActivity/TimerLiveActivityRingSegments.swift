import SwiftUI

nonisolated struct TimerLiveActivityRingSegments: Shape {
    static let count = 12
    static let step = 360.0 / Double(count)

    let isQuarterMark: Bool

    private static let outerInset: CGFloat = 0.5
    private static let dotDiameter: CGFloat = 4.25
    static let trackHeight = dotDiameter + 2 * outerInset

    private let lineWidth: CGFloat = 2.5
    private let lineHeight: CGFloat = 3.5

    static func trackWidth(for diameter: CGFloat) -> CGFloat {
        let radius = diameter / 2 - outerInset
        return 2 * radius * sin(.pi / CGFloat(count))
    }

    func path(in rect: CGRect) -> Path {
        let width = isQuarterMark ? Self.dotDiameter : lineWidth
        let height = isQuarterMark ? Self.dotDiameter : lineHeight
        let mark = CGRect(
            x: rect.midX - width / 2,
            y: rect.minY + Self.outerInset,
            width: width,
            height: height
        )
        return Capsule().path(in: mark)
    }
}
