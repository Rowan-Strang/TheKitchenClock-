import SwiftUI
import WidgetKit

struct TimerLiveActivityPerimeter: View {
    let state: TimerLiveActivityAttributes.ContentState

    @Environment(\.activityFamily) private var activityFamily
    @Environment(\.isActivityFullscreen) private var isActivityFullscreen

    private let edgeInset: CGFloat = 14
    private let segmentGap: CGFloat = 2
    private let segmentCount = 100

    var body: some View {
        if activityFamily == .medium, !isActivityFullscreen {
            GeometryReader { proxy in
                let frame = CGRect(origin: .zero, size: proxy.size).insetBy(dx: edgeInset, dy: edgeInset)
                let perimeter = TimerLiveActivityPerimeterPath(
                    frame: frame,
                    cornerRadii: cornerRadii(for: frame, in: proxy),
                    segmentCount: segmentCount,
                    gap: segmentGap
                )
                ZStack {
                    ForEach(perimeter.placements.indices, id: \.self) { index in
                        let placement = perimeter.placements[index]

                        TimerLiveActivityProgressSegment(
                            state: state,
                            range: placement.range,
                            segmentCount: segmentCount,
                            pitch: perimeter.pitch,
                            gap: segmentGap
                        )
                        .rotationEffect(placement.angle)
                        .position(placement.center)
                    }
                }
            }
            .progressViewStyle(.linear)
            .tint(.white)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    private func cornerRadii(for frame: CGRect, in proxy: GeometryProxy) -> RectangleCornerRadii {
        if #available(iOS 27.0, *), let radii = proxy.concentricCornerRadii(in: frame),
           radii.topLeading > 0 || radii.topTrailing > 0 || radii.bottomLeading > 0 || radii.bottomTrailing > 0 {
            return radii
        }

        let radius: CGFloat = 14
        return RectangleCornerRadii(topLeading: radius, bottomLeading: radius, bottomTrailing: radius, topTrailing: radius)
    }
}
