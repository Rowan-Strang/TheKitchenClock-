import SwiftUI
import WidgetKit

struct FlapBurstClock: View {
    // Enable to restore the 20-frame expanded Island flip when the archive budget allows.
    private static let animateExpandedIsland = false

    let state: TimerLiveActivityAttributes.ContentState
    let isExpanded: Bool

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.activityFamily) private var activityFamily

    var body: some View {
        if !isExpanded && activityFamily == .small {
            TimerLiveActivityCountdown(state: state, font: .title)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let background = isLuminanceReduced ? Color.black : Color(red: 0.065, green: 0.069, blue: 0.077)
            let allowsAnimation = !isExpanded || Self.animateExpandedIsland
            let playback: SplitFlapPlayback = isExpanded ? .expanded : .lockScreen
            SplitFlapDisplay(state: state, playback: allowsAnimation ? playback : nil)
                .padding(isExpanded ? .horizontal : .all)
                // Balance the space the expanded Island reserves above the clock.
                .padding(.bottom, isExpanded ? 18 : 0)
                .frame(height: isExpanded ? 104 : 160)
                .background(isExpanded ? Color.clear : background)
                .activityBackgroundTint(isExpanded ? nil : background)
                .activitySystemActionForegroundColor(isExpanded ? nil : .white)
        }
    }
}
