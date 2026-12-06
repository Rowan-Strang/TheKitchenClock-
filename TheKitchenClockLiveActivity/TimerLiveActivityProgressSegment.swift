import SwiftUI

struct TimerLiveActivityProgressSegment: View {
    let state: TimerLiveActivityAttributes.ContentState
    let index: Int
    let segmentCount: Int

    var body: some View {
        if state.isFinished || state.deadline <= state.startDate {
            ProgressView(value: 1)
        } else {
            // The shared dates schedule the handoffs without ActivityKit content updates.
            ProgressView(timerInterval: boundary(at: index)...boundary(at: index + 1), countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
        }
    }

    private func boundary(at index: Int) -> Date {
        if index == segmentCount {
            return state.deadline
        }

        let duration = state.deadline.timeIntervalSince(state.startDate)
        return state.startDate.addingTimeInterval(duration * Double(index) / Double(segmentCount))
    }
}
