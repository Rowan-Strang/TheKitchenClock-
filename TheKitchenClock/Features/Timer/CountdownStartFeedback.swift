import SwiftUI

struct CountdownStartFeedback: ViewModifier {
    let trigger: Int

    private enum StartFeedbackPhase: CaseIterable {
        case resting
        case lifted
        case landing
        case settled

        var scale: CGFloat {
            switch self {
            case .resting, .settled:
                1
            case .lifted:
                1.13
            case .landing:
                0.98
            }
        }

        var verticalOffset: CGFloat {
            switch self {
            case .resting, .settled:
                0
            case .lifted:
                -10
            case .landing:
                2
            }
        }

        var reducedMotionOpacity: CGFloat {
            switch self {
            case .resting, .settled:
                1
            case .lifted:
                0.7
            case .landing:
                0.9
            }
        }
    }

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    func body(content: Content) -> some View {
        content
            .phaseAnimator(StartFeedbackPhase.allCases, trigger: trigger) { content, phase in
                if accessibilityReduceMotion {
                    content.opacity(phase.reducedMotionOpacity)
                } else {
                    content
                        .scaleEffect(phase.scale)
                        .offset(y: phase.verticalOffset)
                }
            } animation: { _ in
                if accessibilityReduceMotion {
                    .easeInOut(duration: 0.2)
                } else {
                    .spring(duration: 0.45, bounce: 0.4)
                }
            }
    }
}
