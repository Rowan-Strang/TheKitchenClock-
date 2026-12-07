import SwiftUI
import WidgetKit

struct TimerLiveActivityFace: View {
    let state: TimerLiveActivityAttributes.ContentState
    let isExpanded: Bool

    @Environment(\.activityFamily) private var activityFamily
    @Environment(\.isActivityFullscreen) private var isActivityFullscreen

    var body: some View {
        let isSmall = !isExpanded && activityFamily == .small
        let fontScale: CGFloat = isSmall ? 1.2 : (isExpanded ? 1.7 : 2.5)
        let bevelScale: CGFloat = isSmall ? 0.5 : (isExpanded ? 2.0 / 3 : 1)

        TimerLiveActivityCountdown(
            state: state,
            font: .system(.largeTitle, design: .rounded).scaled(by: fontScale)
        )
        .modifier(CountdownBevel(scale: bevelScale))
        .multilineTextAlignment(.center)
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: isSmall ? .infinity : nil)
        .frame(height: isSmall ? nil : (isExpanded ? 104 : 160))
        .overlay {
            if isExpanded || (activityFamily == .medium && !isActivityFullscreen) {
                TimerLiveActivityPerimeter(state: state, edgeInset: isExpanded ? 8 : 14)
            }
        }
        .background {
            if isSmall {
                Color.black
            }
        }
        .activityBackgroundTint(isSmall ? .black : (isExpanded ? nil : .black.opacity(0.85)))
        .activitySystemActionForegroundColor(isSmall || isExpanded ? nil : .white)
    }
}
