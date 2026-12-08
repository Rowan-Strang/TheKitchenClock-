import SwiftUI
import WidgetKit

/// All changing digits share one pair of timed masks per animation frame.
struct FlapBurstClock: View {
    let state: TimerLiveActivityAttributes.ContentState
    let isExpanded: Bool

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.activityFamily) private var activityFamily

    var body: some View {
        let timing = SplitFlapTiming(start: state.startDate, deadline: state.deadline, isExpanded: isExpanded)
        let background = isLuminanceReduced ? Color.black : Color(red: 0.065, green: 0.069, blue: 0.077)
        let isSmall = !isExpanded && activityFamily == .small
        GeometryReader { proxy in
            // Four 192 × 288 flaps plus a 72 × 288 colon.
            let height = min(proxy.size.height, proxy.size.width * 288 / 840)
            let width = height * 840 / 288
            Group {
                if state.isFinished || !timing.supportsAnimation {
                    // The ordinary bitmap font also covers the app's longer timers.
                    SplitFlapCountdown(state: state)
                        .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "SplitFlap-Regular", fixedSize: height))
                        .minimumScaleFactor(0.5)
                } else {
                    Text(.currentDate, format: minuteCode(timing.clockInterval))
                        .font(.custom(isLuminanceReduced ? "FlapNight-Regular" : "FlapBurst-Regular", fixedSize: height))
                        .frame(width: width, height: height)
                        .overlay {
                            if !isSmall && !isLuminanceReduced && !reduceMotion {
                                let artwork = minuteCode(timing.artworkInterval)
                                ZStack {
                                    // Layer zero holds the incoming upper half for the full burst.
                                    ForEach(0...timing.frameCount, id: \.self) { frame in
                                        let first = frame == 0 ? 0 : frame - 1
                                        let last = frame == 0 ? timing.frameCount : frame
                                        Text(.currentDate, format: artwork)
                                            .font(.custom("FlapBlade\(timing.artworkFrame(frame))-Regular", fixedSize: height))
                                            .frame(width: width, height: height)
                                            .clipped()
                                            .mask {
                                                // Only the interval between the two flips is opaque.
                                                ZStack {
                                                    Color.black
                                                    gate(timing.gateInterval(first), width: width, height: height)
                                                    gate(timing.gateInterval(last), width: width, height: height)
                                                        .blendMode(.difference)
                                                }
                                                .compositingGroup()
                                                .luminanceToAlpha()
                                            }
                                    }
                                }
                                .compositingGroup()
                            }
                        }
                }
            }
            .contentTransition(.identity)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(isExpanded ? .horizontal : .all)
        // Balance the space the expanded Island reserves above the clock.
        .padding(.bottom, isExpanded ? 18 : 0)
        .frame(height: isSmall ? nil : (isExpanded ? 104 : 160))
        .background(isExpanded ? Color.clear : background)
        .activityBackgroundTint(isExpanded ? nil : background)
        .activitySystemActionForegroundColor(isExpanded ? nil : .white)
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .accessibilityRepresentation { SplitFlapCountdown(state: state) }
    }

    private func minuteCode(_ interval: Range<Date>) -> SystemFormatStyle.Timer {
        SystemFormatStyle.Timer(countingUpIn: interval, showsHours: false, maxPrecision: .seconds(60))
    }

    private func gate(_ interval: Range<Date>, width: CGFloat, height: CGFloat) -> some View {
        // Sample the centre of the odd/even font's rightmost numeral.
        Text(.currentDate, format: minuteCode(interval))
            .font(.custom("MinuteGate-Regular", fixedSize: 64))
            .foregroundStyle(.white)
            .contentTransition(.identity)
            .multilineTextAlignment(.trailing)
            .frame(width: 384, height: 64, alignment: .trailing)
            .offset(x: 16)
            .frame(width: 32, height: 32, alignment: .trailing)
            .clipped()
            .scaleEffect(x: width / 32, y: height / 32)
            .frame(width: width, height: height)
    }
}
