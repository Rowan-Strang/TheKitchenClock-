import SwiftUI

struct TimerLiveActivityProgressRing: View {
    let state: TimerLiveActivityAttributes.ContentState

    var body: some View {
        Group {
            if state.isFinished {
                ProgressView(value: 0)
            } else {
                ProgressView(timerInterval: state.startDate...state.deadline) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            }
        }
        .progressViewStyle(.circular)
        .tint(.white)
        .frame(width: 20, height: 20)
        .accessibilityLabel("Timer progress")
    }
}
