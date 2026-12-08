import ActivityKit
import SwiftUI
import WidgetKit

struct AirplaneLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AirplaneLiveActivityAttributes.self) { context in
            let state = context.state
            let test = state.testName
            let _ = AirplaneLiveActivityAttributes.logger.notice("Widget is building \(test, privacy: .public) for activity \(context.activityID, privacy: .public)")

            let countdown = Text(.currentDate, format: .timer(countingDownIn: state.start..<state.end))
            let lightSage = Color(red: 0.76, green: 0.78, blue: 0.67)
            let sage = Color(red: 0.66, green: 0.68, blue: 0.57)
            let isSplitFlap = state.clockStyle == .splitFlap
            let isBurst = state.clockStyle == .minuteBurst || state.usesFlapClock
            let graphite = Color(red: 0.065, green: 0.069, blue: 0.077)
            let backgroundTint = (isSplitFlap || isBurst) ? graphite : (state.fontTestDuration != nil ? sage : Color(red: 0.03, green: 0.24, blue: 0.72))
            let plum = Color(red: 0.27, green: 0.17, blue: 0.25)
            let grape = Color(red: 0.58, green: 0.27, blue: 0.73)
            let gradient = LinearGradient(
                colors: [Color(red: 0.71, green: 0.38, blue: 0.85), grape, plum],
                startPoint: .top,
                endPoint: .bottom
            )
            Group {
                if state.usesFlapClock, let style = state.clockStyle {
                    FlapBurstClock(
                        interval: state.displayedInterval,
                        style: style
                    )
                } else if isBurst {
                    MinuteBurstBall(interval: state.start..<state.end)
                } else if isSplitFlap {
                    countdown
                        .font(.custom("SplitFlap-Regular", size: 96, relativeTo: .largeTitle))
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .multilineTextAlignment(.center)
                        .contentTransition(.identity)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal)
                } else if let comparison = state.comparison {
                    TimerEffectComparison(countdown: countdown, comparison: comparison)
                        .foregroundStyle(plum)
                } else if state.fontTestDuration != nil {
                    TimerFontOrbit(interval: state.start..<state.end)
                        .overlay {
                            VStack(spacing: 0) {
                                // The sample sets the gradient height. Only the mask ticks.
                                Text(verbatim: "8:88:88")
                                    .hidden()
                                    .frame(maxWidth: .infinity)
                                    .overlay {
                                        gradient.mask { countdown.foregroundStyle(.white) }
                                    }
                                    .accessibilityRepresentation { countdown }
                                    .font(
                                        .system(.largeTitle, design: .rounded, weight: .black)
                                            .monospacedDigit()
                                            .scaled(by: 1.95)
                                    )
                                    .shadow(color: plum.opacity(0.5), radius: 2.5, y: 2)
                                    .minimumScaleFactor(0.5)

                                Text("Happy Birthday Timely")
                                    .font(.system(.headline, design: .rounded, weight: .semibold))
                                    .foregroundStyle(grape)
                                    .shadow(color: plum.opacity(0.4), radius: 1.5, y: 1)
                                    .minimumScaleFactor(0.75)
                            }
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .padding(.horizontal)
                        }
                } else {
                    AirplaneFlightFrames(state: state)
                        .overlay(alignment: .topTrailing) {
                            countdown
                                .font(.title.bold().monospacedDigit())
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.trailing)
                        }
                        .padding()
                }
            }
            .frame(height: 160)
            .background {
                if isBurst {
                    graphite
                } else if isSplitFlap {
                    graphite
                        .overlay {
                            GradientClockBackground(interval: state.start..<state.end)
                        }
                        .clipped()
                } else {
                    LinearGradient(
                        colors: state.fontTestDuration != nil ? [lightSage, sage] : [
                            Color(red: 0.29, green: 0.59, blue: 0.77),
                            Color(red: 0.57, green: 0.43, blue: 0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
            .activityBackgroundTint(backgroundTint)
            .activitySystemActionForegroundColor(isSplitFlap || isBurst || state.fontTestDuration == nil ? .white : plum)
        } dynamicIsland: { context in
            let state = context.state
            let isBurst = state.clockStyle == .minuteBurst || state.usesFlapClock
            let burstIcon = state.usesFlapClock ? "clock" : (isBurst ? "circle.fill" : "airplane")
            let countdown = Text(.currentDate, format: .timer(
                countingDownIn: state.displayedInterval,
                maxPrecision: .seconds(isBurst ? 60 : 1)
            ))

            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    countdown.font(.title.monospacedDigit())
                }
            } compactLeading: {
                Image(systemName: burstIcon)
                    .accessibilityHidden(true)
            } compactTrailing: {
                countdown.font(.caption.monospacedDigit())
            } minimal: {
                Image(systemName: burstIcon)
                    .accessibilityLabel(isBurst ? "Burst test" : "Airplane test")
            }
        }
    }
}
