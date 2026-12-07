import SwiftUI

struct TimerLiveActivityProgressRing: View {
    let state: TimerLiveActivityAttributes.ContentState

    // Fit within the system's vertical content area in both compact and minimal presentations.
    private let diameter: CGFloat = 26

    var body: some View {
        let segmentCount = TimerLiveActivityRingSegments.count
        let step = TimerLiveActivityRingSegments.step
        let trackWidth = TimerLiveActivityRingSegments.trackWidth(for: diameter)
        let trackHeight = TimerLiveActivityProgressSegment.trackHeight

        ZStack {
            ForEach(1...segmentCount, id: \.self) { hour in
                Group {
                    if state.isFinished || state.deadline <= state.startDate {
                        ProgressView(value: 0)
                    } else {
                        // Drain counterclockwise, starting with the mark at 12 o'clock.
                        let slot = state.deadline.timeIntervalSince(state.startDate) / Double(segmentCount)
                        let end = state.deadline.addingTimeInterval(-Double(hour - 1) * slot)
                        let start = hour == segmentCount ? state.startDate : end.addingTimeInterval(-slot)

                        ProgressView(timerInterval: start...end, countsDown: true) {
                            EmptyView()
                        } currentValueLabel: {
                            EmptyView()
                        }
                    }
                }
                .frame(width: diameter, height: trackHeight)
                .scaleEffect(
                    x: trackWidth / diameter,
                    y: TimerLiveActivityRingSegments.trackHeight / trackHeight,
                    anchor: .top
                )
                .frame(width: diameter, height: diameter, alignment: .top)
                .clipShape(TimerLiveActivityRingSegments(isQuarterMark: hour.isMultiple(of: 3)))
                .rotationEffect(.degrees(Double(hour) * step))
            }
        }
        .progressViewStyle(.linear)
        .tint(.white)
        .environment(\.layoutDirection, .leftToRight)
        .frame(width: diameter, height: diameter)
        .accessibilityLabel("Timer progress")
    }
}
