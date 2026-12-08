import SwiftUI

/// Keep the grid and interval fixed while isolating one shader per launch.
struct TimerEffectComparison: View {
    typealias Comparison = AirplaneLiveActivityAttributes.ContentState.Comparison

    let countdown: Text
    let comparison: Comparison

    var body: some View {
        let timer = countdown.font(.system(.title, design: .rounded, weight: .black).monospacedDigit())
        Grid(verticalSpacing: 0) {
            GridRow {
                sample(.colourBands, timer: timer)
                sample(.waveDistortion, timer: timer)
            }
            GridRow {
                sample(.layerEcho, timer: timer)
                sample(.maskedChecks, timer: timer)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .multilineTextAlignment(.center)
        .padding(.horizontal)
    }

    private func sample(_ position: Comparison, timer: Text) -> some View {
        let effect: Comparison = comparison == position ? position : .control
        return VStack(spacing: 0) {
            Text(effect.title).font(.caption)
            switch effect {
            case .control:
                timer
            case .colourBands:
                timer.colorEffect(ShaderLibrary.timerBands())
            case .waveDistortion:
                timer.distortionEffect(ShaderLibrary.timerWave(), maxSampleOffset: CGSize(width: 0, height: 4))
            case .layerEcho:
                timer.layerEffect(ShaderLibrary.timerEcho(), maxSampleOffset: CGSize(width: 5, height: 3))
            case .maskedChecks:
                Rectangle()
                    .fill(ShaderLibrary.timerChecks())
                    .mask { timer.foregroundStyle(.white) }
                    .accessibilityRepresentation { countdown }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
