import SwiftUI

struct TimerLiveActivityProgressBar: View {
    let state: TimerLiveActivityAttributes.ContentState
    let index: Int

    private let segmentsPerBar = 12
    private let barCount = 6

    var body: some View {
        let firstSegment = index * segmentsPerBar

        HStack(spacing: 2) {
            ForEach(firstSegment..<(firstSegment + segmentsPerBar), id: \.self) { segment in
                TimerLiveActivityProgressSegment(
                    state: state,
                    index: segment,
                    segmentCount: barCount * segmentsPerBar
                )
            }
        }
    }
}
