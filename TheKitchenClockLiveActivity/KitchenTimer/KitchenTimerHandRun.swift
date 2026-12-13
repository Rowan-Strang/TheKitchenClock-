import SwiftUI

/// The sloping edges form a complete triangle. A second mask switches the
/// entire hand between tracks at their shared dates, including on the bends.
struct KitchenTimerHandRun: View {
    let dial: KitchenTimerDial
    let run: ClosedRange<CGFloat>
    let interval: ClosedRange<Date>

    var body: some View {
        let track = dial.handTrack(for: run)
        let active = dial.handInterval(for: run, in: interval)
        let height = KitchenTimerDial.handLength
        let width = track.travel + KitchenTimerDial.handWidth
        let slope = KitchenTimerDial.handWidth / (2 * height)
        let midpoint = (run.lowerBound + run.upperBound) / 2
        // The tip covers more ground than the hand's center around a bend.
        let speed = track.travel / (run.upperBound - run.lowerBound)
        // Keep the fixed end of the bar outside this window, including at noon.
        let countsDown = midpoint > dial.length / 2
        let edge = progress(in: interval, countsDown: countsDown)
            .frame(width: dial.length, height: TimerLiveActivityProgressSegment.trackHeight)
            .scaleEffect(x: countsDown ? speed : -speed, y: height)
            .offset(x: (dial.length / 2 - midpoint) * speed)
            .frame(width: width, height: height)

        KitchenTimerHand.enamel
            .frame(width: width, height: height)
            .mask {
                ZStack {
                    Color.black
                    edge.transformEffect(CGAffineTransform(a: 1, b: 0, c: slope, d: 1, tx: 0, ty: 0))
                    edge.transformEffect(CGAffineTransform(a: 1, b: 0, c: -slope, d: 1, tx: 0, ty: 0))
                        .blendMode(.difference)
                }
                .compositingGroup()
                .contrast(5)
                .luminanceToAlpha()
            }
            .mask {
                ZStack {
                    Color.black
                    if run.upperBound == dial.length {
                        Color.white
                    } else {
                        transition(at: active.lowerBound)
                    }
                    // Leave the last hand at noon until the finished state takes over.
                    if run.lowerBound > 0 {
                        transition(at: active.upperBound)
                            .blendMode(.difference)
                    }
                }
                // Sample the same central point for every run. A full-width
                // transition can wipe across the hand on a change of angle.
                .frame(width: KitchenTimerDial.handWidth * 2, height: TimerLiveActivityProgressSegment.trackHeight)
                .compositingGroup()
                .contrast(5)
                .luminanceToAlpha()
                .frame(width: 2, height: 2)
                .clipped()
                .scaleEffect(x: width, y: height)
            }
            .rotationEffect(track.angle, anchor: .top)
            .position(x: track.tipMidpoint.x, y: track.tipMidpoint.y + height / 2)
    }

    // Center the one-millisecond transition on the shared handoff date.
    private func transition(at date: Date) -> some View {
        let start = date.addingTimeInterval(-0.0005)
        let end = date.addingTimeInterval(0.0005)
        return progress(in: start...end, countsDown: false)
    }

    private func progress(in dates: ClosedRange<Date>, countsDown: Bool) -> some View {
        ProgressView(timerInterval: dates, countsDown: countsDown) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(.white)
    }
}
