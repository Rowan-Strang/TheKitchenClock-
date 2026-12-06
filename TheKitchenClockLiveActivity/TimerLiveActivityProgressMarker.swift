import SwiftUI

struct TimerLiveActivityProgressMarker: View {
    let state: TimerLiveActivityAttributes.ContentState
    let segmentIndex: Int
    let segmentCount: Int
    let diameter: CGFloat

    var body: some View {
        let trackHeight = TimerLiveActivityProgressSegment.trackHeight

        Group {
            if state.isFinished || state.deadline <= state.startDate {
                ProgressView(value: 0)
            } else {
                // The dot finishes exactly at its quarter mark, with 12 o'clock ending at the deadline.
                let slotDuration = state.deadline.timeIntervalSince(state.startDate) / Double(segmentCount)
                let end = state.deadline.addingTimeInterval(-Double(segmentIndex) * slotDuration)
                let start = end.addingTimeInterval(-slotDuration)
                ProgressView(timerInterval: start...end, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            }
        }
        .frame(width: diameter, height: trackHeight)
        .scaleEffect(x: 1, y: diameter / trackHeight)
        .frame(width: diameter, height: diameter)
        .clipShape(.circle)
    }
}
