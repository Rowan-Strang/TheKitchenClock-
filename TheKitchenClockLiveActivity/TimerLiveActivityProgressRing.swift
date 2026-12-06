import SwiftUI

struct TimerLiveActivityProgressRing: View {
    let state: TimerLiveActivityAttributes.ContentState

    private let diameter: CGFloat = 20

    var body: some View {
        let segmentCount = TimerLiveActivityRingSegments.count
        let step = TimerLiveActivityRingSegments.step
        let trackWidth = TimerLiveActivityRingSegments.trackWidth(for: diameter)

        ZStack {
            ForEach(0..<segmentCount, id: \.self) { index in
                Group {
                    if state.isFinished || state.deadline <= state.startDate {
                        ProgressView(value: 0)
                    } else {
                        // Clockwise indices drain in reverse, from the segment just left of 12 o'clock.
                        let slot = state.deadline.timeIntervalSince(state.startDate) / Double(segmentCount)
                        let end = state.deadline.addingTimeInterval(-Double(index) * slot)
                        let start = index == segmentCount - 1 ? state.startDate : end.addingTimeInterval(-slot)

                        ProgressView(timerInterval: start...end, countsDown: true) {
                            EmptyView()
                        } currentValueLabel: {
                            EmptyView()
                        }
                    }
                }
                .frame(width: diameter, height: TimerLiveActivityProgressSegment.trackHeight)
                .scaleEffect(x: trackWidth / diameter, y: 1)
                .frame(width: diameter, height: diameter, alignment: .top)
                .clipShape(TimerLiveActivityRingSegments())
                .rotationEffect(.degrees((Double(index) + 0.5) * step))
            }
        }
        .progressViewStyle(.linear)
        .tint(.white)
        .environment(\.layoutDirection, .leftToRight)
        .frame(width: diameter, height: diameter)
        .accessibilityLabel("Timer progress")
    }
}
