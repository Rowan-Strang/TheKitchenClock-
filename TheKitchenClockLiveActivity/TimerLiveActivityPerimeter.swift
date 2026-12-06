import SwiftUI
import WidgetKit

struct TimerLiveActivityPerimeter: View {
    let state: TimerLiveActivityAttributes.ContentState
    let height: CGFloat

    @Environment(\.activityFamily) private var activityFamily
    @Environment(\.isActivityFullscreen) private var isActivityFullscreen

    private let edgeInset: CGFloat = 14
    private let cornerInset: CGFloat = 26

    var body: some View {
        if activityFamily == .medium, !isActivityFullscreen {
            let sideLength = height - 2 * cornerInset

            VStack {
                HStack {
                    TimerLiveActivityProgressSegment(state: state, index: 5)
                    TimerLiveActivityProgressSegment(state: state, index: 0)
                }

                Spacer(minLength: 0)

                HStack {
                    TimerLiveActivityProgressSegment(state: state, index: 3)
                        .rotationEffect(.degrees(180))
                    TimerLiveActivityProgressSegment(state: state, index: 2)
                        .rotationEffect(.degrees(180))
                }
            }
            .padding(.horizontal, cornerInset)
            .padding(.vertical, edgeInset)
            .overlay {
                HStack {
                    TimerLiveActivityProgressSegment(state: state, index: 4)
                        .frame(width: sideLength)
                        .rotationEffect(.degrees(-90))
                        .frame(width: 0)

                    Spacer(minLength: 0)

                    TimerLiveActivityProgressSegment(state: state, index: 1)
                        .frame(width: sideLength)
                        .rotationEffect(.degrees(90))
                        .frame(width: 0)
                }
                .padding(.horizontal, edgeInset)
            }
            .progressViewStyle(.linear)
            .tint(.cyan)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}
