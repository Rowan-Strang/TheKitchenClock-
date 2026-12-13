import SwiftUI

struct TimerSurfaceButton<Content: View>: View {
    let isReady: Bool
    let canStart: Bool
    let isStarting: Bool
    let isAwaitingCompletionAcknowledgement: Bool
    let isAwaitingRepeatCycleAcknowledgement: Bool
    let accessibilityValue: String
    let onStart: () async -> Void
    let onEnableRepeatAndStart: () async -> Void
    let onEnableRepeatFromFinishedOneShot: () async -> Void
    let onAcknowledge: () async -> Void
    let onCancelAlarm: () async -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        let isCompact = verticalSizeClass == .compact
        let face = ConcentricRectangle(corners: .concentric(minimum: isCompact ? 36 : 52))
        let topBezel: CGFloat = isCompact ? 56 : 120
        let bottomBezel: CGFloat = isCompact ? 24 : 45

        timerControl(in: face)
            .background(in: face)
            .padding(.top, topBezel)
            .padding(.bottom, bottomBezel)
            .background {
                Color.black.allowsHitTesting(false)
            }
    }

    @ViewBuilder
    private func timerControl(in face: ConcentricRectangle) -> some View {
        if isReady {
            Button(action: start) {
                content()
                    .contentShape(face)
            }
            .buttonStyle(.plain)
            .disabled(isStarting || !canStart)
            .accessibilityLabel("Start timer")
            .accessibilityValue(accessibilityValue)
            .accessibilityHint(canStart
                ? "Double-tap to start. Use the Start Repeating Timer action to enable repeat and start."
                : "Set a duration before starting.")
            .accessibilityAction(named: "Start Repeating Timer", startRepeating)
            .contentShape(face)
            .highPriorityGesture(
                LongPressGesture(minimumDuration: 0.75).onEnded { _ in startRepeating() }
                    .exclusively(before:
                        TapGesture(count: 2).onEnded { startRepeating() }
                            .exclusively(before: TapGesture().onEnded { start() })
                    ),
                isEnabled: canStart && !isStarting
            )
        } else if isAwaitingCompletionAcknowledgement {
            Button {
                Task {
                    await onAcknowledge()
                }
            } label: {
                content()
                    .contentShape(face)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Acknowledge timer alarm")
            .accessibilityValue(accessibilityValue)
            .accessibilityHint(
                isAwaitingRepeatCycleAcknowledgement
                    ? "Double-tap to dismiss the alarm while the next cycle continues. Touch and hold to clear the alarm and stop repeating."
                    : "Double-tap to dismiss the alarm and return to the configured duration. Touch and hold to start repeating from this timer's original finish time."
            )
            .accessibilityAction(named: isAwaitingRepeatCycleAcknowledgement ? "Stop Repeating Timer" : "Start Repeating Timer") {
                Task {
                    if isAwaitingRepeatCycleAcknowledgement {
                        await onCancelAlarm()
                    } else {
                        await onEnableRepeatFromFinishedOneShot()
                    }
                }
            }
            .contentShape(face)
            .highPriorityGesture(
                LongPressGesture(minimumDuration: 0.75)
                    .onEnded { _ in
                        Task {
                            if isAwaitingRepeatCycleAcknowledgement {
                                await onCancelAlarm()
                            } else {
                                await onEnableRepeatFromFinishedOneShot()
                            }
                        }
                    }
            )
        } else {
            content()
        }
    }

    private func start() {
        Task {
            await onStart()
        }
    }

    private func startRepeating() {
        Task {
            await onEnableRepeatAndStart()
        }
    }
}
