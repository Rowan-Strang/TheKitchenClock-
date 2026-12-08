import SwiftUI

/// Native minute countdown for the Dynamic Island and the accessible clock.
struct SplitFlapCountdown: View {
    let state: TimerLiveActivityAttributes.ContentState

    var body: some View {
        if state.isFinished || state.deadline <= state.startDate {
            Text(verbatim: "00:00")
        } else {
            Text(.currentDate, format: .timer(
                countingDownIn: state.startDate..<state.deadline,
                showsHours: true,
                maxPrecision: .seconds(60)
            ))
        }
    }
}
