import SwiftUI

struct TimerLiveActivityProgressSegment: View {
    static let trackHeight: CGFloat = 4

    let state: TimerLiveActivityAttributes.ContentState
    let range: Range<Int>
    let segmentCount: Int
    let pitch: CGFloat
    let barLength: CGFloat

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
        .frame(width: CGFloat(range.count) * pitch, height: Self.trackHeight, alignment: .leading)
        .clipShape(barOutlines)
    }

    private var barOutlines: Path {
        let radius = Self.trackHeight / 2
        let inset = (pitch - barLength) / 2
        return Path { path in
            for index in 0..<range.count {
                let rect = CGRect(
                    x: CGFloat(index) * pitch + inset,
                    y: 0,
                    width: barLength,
                    height: Self.trackHeight
                )
                path.addRoundedRect(in: rect, cornerSize: CGSize(width: radius, height: radius), style: .circular)
            }
        }
    }
}
