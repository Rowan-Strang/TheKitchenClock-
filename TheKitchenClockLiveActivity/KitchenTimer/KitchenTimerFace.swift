import SwiftUI
import WidgetKit

struct KitchenTimerFace: View {
    let state: TimerLiveActivityAttributes.ContentState

    @Environment(\.activityFamily) private var activityFamily
    @Environment(\.isActivityFullscreen) private var isActivityFullscreen
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        if activityFamily == .medium && !isActivityFullscreen {
            GeometryReader { proxy in
                let dial = KitchenTimerDial(size: proxy.size, cornerRadius: cornerRadius(in: proxy))
                let scale = KitchenTimerScale(duration: state.deadline.timeIntervalSince(state.startDate))
                ZStack {
                    KitchenTimerHousing(dial: dial, scale: scale)
                    TimerLiveActivityCountdown(
                        state: state,
                        font: .system(.largeTitle, design: .rounded).scaled(by: 1.52),
                        weight: .medium,
                        minimumScaleFactor: 0.25
                    )
                    .multilineTextAlignment(.center)
                    .foregroundStyle(KitchenTimerHousing.ink.opacity(contrast == .increased ? 1 : 0.8))
                    .shadow(color: .white.opacity(0.55), radius: 0.4, y: 0.65)
                    .frame(width: max(0, dial.readout.width - 24), height: dial.readout.height - 6)
                    KitchenTimerHand(dial: dial, scale: scale, state: state)
                }
            }
            .frame(height: 160)
            .activityBackgroundTint(KitchenTimerHousing.cream)
            .activitySystemActionForegroundColor(KitchenTimerHousing.ink)
        } else {
            TimerLiveActivityFace(state: state, isExpanded: false)
        }
    }

    private func cornerRadius(in proxy: GeometryProxy) -> CGFloat {
        if #available(iOS 27.0, *),
           let radii = proxy.concentricCornerRadii(in: CGRect(origin: .zero, size: proxy.size)),
           radii.topLeading > 0 {
            return radii.topLeading
        }
        return 32
    }
}
