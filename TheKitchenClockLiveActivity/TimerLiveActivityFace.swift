import SwiftUI
import WidgetKit

struct TimerLiveActivityFace: View {
    let state: TimerLiveActivityAttributes.ContentState
    let isExpanded: Bool

    @Environment(\.activityFamily) private var activityFamily
    @Environment(\.isActivityFullscreen) private var isActivityFullscreen

    var body: some View {
        TimerLiveActivityCountdown(
            state: state,
            font: .system(.largeTitle, design: .rounded).scaled(by: isExpanded ? 1.7 : 2.5)
        )
        .modifier(CountdownBevel(scale: isExpanded ? 2.0 / 3 : 1))
        .multilineTextAlignment(.center)
        .padding(.horizontal)
        .frame(maxWidth: .infinity)
        .frame(height: isExpanded ? 104 : 160)
        .overlay {
            if isExpanded || (activityFamily == .medium && !isActivityFullscreen) {
                TimerLiveActivityPerimeter(state: state, edgeInset: isExpanded ? 8 : 14)
            }
        }
    }
}
