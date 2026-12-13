import SwiftUI

/// All changing digits share one pair of timed masks per animation frame.
struct SplitFlapFace: View {
    let timing: SplitFlapTiming
    let height: CGFloat
    let allowsAnimation: Bool
    var isWallClock = false
    var showsSeconds = false

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let width = height * (showsSeconds ? 384 : 840) / 288
        let baseFont = isWallClock ? "WallClockFace-Regular" : (isLuminanceReduced ? "FlapNight-Regular" : "FlapBurst-Regular")
        let bladeFamily = isWallClock ? "WallClockBlade" : "FlapBlade"
        readout(timing.clockInterval)
            .font(.custom(baseFont, fixedSize: height))
            .frame(width: width, height: height)
            .overlay {
                if allowsAnimation && !isLuminanceReduced && !reduceMotion {
                    let interval = showsSeconds ? timing.secondsArtworkInterval : timing.artworkInterval
                    let artwork = Text(.currentDate, format: timerCode(interval))
                    ZStack {
                        // Layer zero holds the incoming upper half for the full burst.
                        ForEach(0...timing.frameCount, id: \.self) { frame in
                            let first = frame == 0 ? 0 : frame - 1
                            // Hold both seated halves until the base takes over.
                            let holdEnd = timing.frameCount + (showsSeconds ? 5 : 0)
                            let last = frame == 0 || frame == timing.frameCount ? holdEnd : frame
                            artwork
                                .font(.custom("\(bladeFamily)\(timing.artworkFrame(frame))-Regular", fixedSize: height))
                                // The delayed timer reads M:SS. Reveal only its final digit pair.
                                .multilineTextAlignment(showsSeconds ? .trailing : .center)
                                .frame(width: showsSeconds ? height * 10 : width, height: height,
                                       alignment: showsSeconds ? .trailing : .center)
                                .frame(width: width, height: height, alignment: .trailing)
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

    private func readout(_ interval: Range<Date>) -> Text {
        if showsSeconds {
            return Text(.currentDate, format: .verbatim("\(second: .twoDigits)", locale: Locale(identifier: "en_US_POSIX"),
                                                        timeZone: .gmt, calendar: Calendar(identifier: .gregorian)))
        }
        return Text(.currentDate, format: timerCode(interval))
    }

    private func timerCode(_ interval: Range<Date>) -> SystemFormatStyle.Timer {
        SystemFormatStyle.Timer(countingUpIn: interval, showsHours: false, maxPrecision: .seconds(showsSeconds ? 1 : 60))
    }

    private func gate(_ interval: Range<Date>, width: CGFloat, height: CGFloat) -> some View {
        // Sample the centre of the odd/even font's rightmost numeral.
        Text(.currentDate, format: timerCode(interval))
            .font(.custom("MinuteGate-Regular", fixedSize: 64))
            .foregroundStyle(.white)
            .contentTransition(.identity)
            .multilineTextAlignment(.trailing)
            .frame(width: showsSeconds ? 640 : 384, height: 64, alignment: .trailing)
            .offset(x: 16)
            .frame(width: 32, height: 32, alignment: .trailing)
            .clipped()
            .scaleEffect(x: width / 32, y: height / 32)
            .frame(width: width, height: height)
    }
}
