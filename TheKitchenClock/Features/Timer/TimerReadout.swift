import SwiftUI

struct TimerReadout: View {
    let viewModel: TimerViewModel
    let startFeedbackTrigger: Int

    var body: some View {
        let timerFormat = viewModel.runningCountdownInterval.map {
            TimerDisplayTiming.format(start: $0.lowerBound, deadline: $0.upperBound)
        }

        VStack {
            Spacer(minLength: 0)

            VStack {
                if viewModel.style == .splitFlap {
                    SplitFlapTimerDisplay(
                        duration: viewModel.state == .finished ? .zero : viewModel.selectedDuration,
                        deadline: viewModel.runningCountdownInterval?.upperBound
                    )
                    .modifier(CountdownStartFeedback(trigger: startFeedbackTrigger))

                    if viewModel.isAwaitingRepeatCycleAcknowledgement {
                        SplitFlapTimerDisplay(duration: .zero, accessibilityLabel: "Previous cycle complete")
                    }
                } else if let completedCycleDisplayText = viewModel.completedCycleDisplayText {
                    CountdownDisplay(
                        text: viewModel.displayText,
                        timerFormat: timerFormat,
                        fontScale: 2,
                        startFeedbackTrigger: startFeedbackTrigger
                    )

                    CountdownDisplay(
                        text: completedCycleDisplayText,
                        accessibilityLabel: "Previous cycle complete"
                    )
                } else {
                    CountdownDisplay(
                        text: viewModel.displayText,
                        timerFormat: timerFormat,
                        startFeedbackTrigger: startFeedbackTrigger
                    )
                }
            }
            .frame(maxWidth: .infinity)

            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
