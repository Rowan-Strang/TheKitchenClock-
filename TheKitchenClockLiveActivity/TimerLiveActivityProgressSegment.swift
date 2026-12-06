import SwiftUI

struct TimerLiveActivityProgressSegment: View {
    let state: TimerLiveActivityAttributes.ContentState
    let range: Range<Int>
    let segmentCount: Int
    let pitch: CGFloat
    let gap: CGFloat

    private let trackHeight: CGFloat = 4

    var body: some View {
        // The fill retreats towards the start of the clockwise path, so the bars empty anticlockwise.
        Group {
            if state.isFinished || state.deadline <= state.startDate {
                ProgressView(value: 0)
            } else {
                ProgressView(timerInterval: state.startDate...state.deadline, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            }
        }
        .frame(width: CGFloat(segmentCount) * pitch)
        .offset(x: -CGFloat(range.lowerBound) * pitch)
        .frame(width: CGFloat(range.count) * pitch, height: trackHeight, alignment: .leading)
        .clipShape(barOutlines)
    }

    private var barOutlines: Path {
        let radius = trackHeight / 2
        return Path { path in
            for index in 0..<range.count {
                let rect = CGRect(
                    x: CGFloat(index) * pitch + gap / 2,
                    y: 0,
                    width: pitch - gap,
                    height: trackHeight
                )
                path.addRoundedRect(in: rect, cornerSize: CGSize(width: radius, height: radius), style: .circular)
            }
        }
    }
}
