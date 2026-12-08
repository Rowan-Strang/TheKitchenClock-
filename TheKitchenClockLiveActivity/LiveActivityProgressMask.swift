import SwiftUI

struct LiveActivityProgressMask: View {
    let cue: Date
    let countsDown: Bool
    let size: CGFloat

    var body: some View {
        let trackHeight = TimerLiveActivityProgressSegment.trackHeight
        // The transition is 1 ms. iOS controls when the mask is redrawn.
        let transition = cue...cue.addingTimeInterval(0.001)

        ProgressView(timerInterval: transition, countsDown: countsDown) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(.white)
        .frame(width: size, height: trackHeight)
        .background(.black)
        .compositingGroup()
        .contrast(12)
        .luminanceToAlpha()
        .scaleEffect(x: 1, y: 2 * size / trackHeight)
        .frame(height: size)
    }
}
