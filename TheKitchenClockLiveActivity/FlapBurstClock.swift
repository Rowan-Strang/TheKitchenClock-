import SwiftUI

/// All changing digits share one pair of timed masks per animation frame.
struct FlapBurstClock: View {
    let interval: Range<Date>
    let style: AirplaneLiveActivityAttributes.ContentState.ClockStyle

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // The single-flap comparison samples every second image in the same set.
    private static let colourFrameCount = 30
    private var mechanical: Bool { style == .mechanicalFlaps }
    private var frameCount: Int {
        if mechanical { return 40 }
        return style == .flapBurst ? 15 : Self.colourFrameCount
    }

    // Play the selected poses at their original cadence. Colour tests
    // still spread their frames across the entire final second.
    private var framesPerSecond: Double { mechanical ? 60 : Double(frameCount) }

    private func fontName(for frame: Int) -> String {
        if mechanical { return "FlapBlade\(frame)-Regular" }
        return "FlapFrame\(frame * Self.colourFrameCount / frameCount)-Regular"
    }

    var body: some View {
        // Both fonts map 100...700 to 10:00...00:00. Starting at 08:00
        // enters the same sequence at 220, keeping the original test available.
        let origin = interval.upperBound.addingTimeInterval(-700 * 60)
        let format = SystemFormatStyle.Timer(
            countingUpIn: origin..<interval.upperBound,
            showsHours: false,
            maxPrecision: .seconds(60)
        )
        GeometryReader { proxy in
            // Original artwork is four 192 × 288 flaps plus a 72 × 288 colon.
            let height = min(proxy.size.height, proxy.size.width * 288 / 840)
            let width = height * 840 / 288
            let overlayWidth = style == .flapBurst ? height * 192 / 288 : width
            Text(.currentDate, format: format)
                .contentTransition(.identity)
                .multilineTextAlignment(.center)
                .frame(width: width, height: height)
                .overlay(alignment: .trailing) {
                    if !isLuminanceReduced && !reduceMotion {
                        ZStack {
                            // Layer zero holds the incoming upper half throughout
                            // the burst. The base clock supplies the outgoing lower half.
                            ForEach((mechanical ? 0 : 1)...frameCount, id: \.self) { frame in
                                let first = frame == 0 ? 0 : frame - 1
                                let last = frame == 0 ? frameCount : frame
                                Text(.currentDate, format: format)
                                    .font(.custom(fontName(for: frame), fixedSize: height))
                                    .contentTransition(.identity)
                                    .multilineTextAlignment(.center)
                                    .frame(width: width, height: height)
                                    .frame(width: overlayWidth, height: height, alignment: .trailing)
                                    .clipped()
                                    .mask {
                                        // The mask is open only while its two gates differ.
                                        ZStack {
                                            Color.black
                                            gate(first, width: overlayWidth, height: height)
                                            gate(last, width: overlayWidth, height: height)
                                                .blendMode(.difference)
                                        }
                                        .compositingGroup()
                                        .luminanceToAlpha()
                                    }
                            }
                        }
                        .compositingGroup()
                        .blendMode(mechanical ? .normal : .screen)
                    }
                }
                .font(.custom("FlapBurst-Regular", fixedSize: height))
                .lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding()
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .accessibilityRepresentation {
            Text(.currentDate, format: .timer(countingDownIn: interval, maxPrecision: .seconds(60)))
        }
    }

    private func gate(_ boundary: Int, width: CGFloat, height: CGFloat) -> some View {
        // One extra boundary closes the last frame exactly at :00.
        let lead = Double(frameCount - boundary) / framesPerSecond
        let start = interval.lowerBound.addingTimeInterval(-lead)
        let end = interval.upperBound.addingTimeInterval(-lead)
        let format = SystemFormatStyle.Timer(
            countingUpIn: start..<end,
            showsHours: false,
            maxPrecision: .seconds(60)
        )
        // Sample the centre of the last numeral in the same font as Minute Burst.
        return Text(.currentDate, format: format)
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
