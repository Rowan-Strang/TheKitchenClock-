import SwiftUI

struct KitchenTimerHand: View {
    let dial: KitchenTimerDial
    let scale: KitchenTimerScale
    let state: TimerLiveActivityAttributes.ContentState

    var body: some View {
        ZStack {
            if state.isFinished || state.deadline <= state.startDate {
                let width = KitchenTimerDial.handWidth
                let height = KitchenTimerDial.handLength
                Path { path in
                    path.move(to: CGPoint(x: width / 2, y: 0))
                    path.addLine(to: CGPoint(x: width, y: height))
                    path.addLine(to: CGPoint(x: 0, y: height))
                    path.closeSubpath()
                }
                .fill(Self.enamel)
                .frame(width: width, height: height)
                .position(dial.position(at: 0).point)
            } else {
                let interval = scale.handInterval(endingAt: state.deadline)
                ForEach(dial.runs, id: \.lowerBound) { run in
                    KitchenTimerHandRun(dial: dial, run: run, interval: interval)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .compositingGroup()
        .shadow(color: .black.opacity(0.55), radius: 0.6, y: 1)
        .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1.5)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    static let enamel = LinearGradient(
        stops: [
            .init(color: Color(red: 0.81, green: 0.055, blue: 0.02), location: 0),
            .init(color: Color(red: 0.99, green: 0.21, blue: 0.085), location: 0.65),
            .init(color: Color(red: 1, green: 0.39, blue: 0.25), location: 0.77),
            .init(color: Color(red: 0.88, green: 0.08, blue: 0.025), location: 0.86),
            .init(color: Color(red: 0.61, green: 0.035, blue: 0.015), location: 1)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}
