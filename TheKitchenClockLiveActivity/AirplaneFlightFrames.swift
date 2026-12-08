import SwiftUI

struct AirplaneFlightFrames: View {
    let state: AirplaneLiveActivityAttributes.ContentState

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var preferredSize: CGFloat = 68

    var body: some View {
        let size = min(preferredSize, 92)
        let lastFrame = AirplaneLiveActivityAttributes.ContentState.frameCount - 1
        let plane = Text(verbatim: "✈️")
            .font(.largeTitle.scaled(by: 1.35))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .rotationEffect(.degrees(45))
            .frame(width: size, height: size)

        Group {
            if reduceMotion {
                plane
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                AirplaneFlightLayout(spriteSize: size) {
                    ForEach(1..<lastFrame, id: \.self) { frame in
                        let show = state.frameBoundary(frame)
                        let hide = state.frameBoundary(frame + 1)

                        plane.mask {
                            LiveActivityProgressMask(cue: show, countsDown: false, size: size)
                                .mask {
                                    LiveActivityProgressMask(cue: hide, countsDown: true, size: size)
                                }
                        }
                    }
                }
                .compositingGroup()
                .shadow(color: .white.opacity(0.28), radius: 1.2, x: -3, y: 0)
                .blur(radius: 0.7)
                .overlay(alignment: .leading) {
                    plane.mask {
                        LiveActivityProgressMask(cue: state.frameBoundary(1), countsDown: true, size: size)
                    }
                }
                .overlay(alignment: .trailing) {
                    plane.mask {
                        LiveActivityProgressMask(cue: state.frameBoundary(lastFrame), countsDown: false, size: size)
                    }
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
