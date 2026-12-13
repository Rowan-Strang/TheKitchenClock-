import SwiftUI

struct SplitFlapTimerDisplay: View {
    let duration: Duration
    var deadline: Date?
    var accessibilityLabel: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        if let deadline {
            let schedule = SplitFlapCountdownSchedule(
                deadline: deadline,
                animates: !reduceMotion && scenePhase == .active
            )
            TimelineView(schedule) { context in
                let pose = schedule.pose(at: context.date)
                if pose.frame != nil, context.cadence == .live {
                    TimelineView(.animation(minimumInterval: SplitFlapCountdownSchedule.frameInterval)) { animation in
                        let current = schedule.pose(at: animation.date)
                        SplitFlapArtwork(minutes: current.minutes, frame: current.frame)
                    }
                } else {
                    SplitFlapArtwork(minutes: pose.minutes)
                }
            }
            .accessibilityRepresentation {
                Text(.currentDate, format: .timer(
                    countingDownIn: Date.distantPast..<deadline,
                    showsHours: true,
                    maxPrecision: .seconds(60)
                ))
            }
        } else {
            SplitFlapArtwork(minutes: Int(duration.components.seconds / 60))
                .accessibilityLabel(Text(accessibilityLabel ?? TimerDurationFormatter.string(for: duration, showsSeconds: false)))
        }
    }
}
