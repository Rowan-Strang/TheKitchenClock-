import SwiftUI

/// Each minute boundary is shared by the departing and arriving positions.
struct MinuteBurstBall: View {
    let interval: Range<Date>

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let frameCount = 30

    var body: some View {
        let elapsed = SystemFormatStyle.Timer(
            countingUpIn: interval,
            maxPrecision: isLuminanceReduced ? .seconds(60) : .seconds(1)
        )
        VStack {
            Text(.currentDate, format: elapsed)
                .font(.title.bold().monospacedDigit())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .contentTransition(.identity)
                .padding(.top)

            GeometryReader { proxy in
                let slot = proxy.size.width / CGFloat(Self.frameCount)
                let diameter = slot * 0.86
                ZStack {
                    Capsule()
                        .fill(.white.opacity(0.2))
                        .frame(height: 2)
                        .padding(.horizontal, slot / 2)

                    HStack(spacing: 0) {
                        ForEach(0..<Self.frameCount, id: \.self) { _ in
                            Circle()
                                .fill(.orange.gradient)
                                .frame(width: diameter, height: diameter)
                                .frame(width: slot)
                        }
                    }
                    .mask {
                        // White difference on black acts as XOR. Each step toggles two
                        // slots. After the last step every slot has toggled twice.
                        ZStack(alignment: .leading) {
                            Color.black
                            Color.white.frame(width: slot)
                            if !reduceMotion && !isLuminanceReduced {
                                ForEach(0..<Self.frameCount, id: \.self) { index in
                                    gate(index, slot: slot)
                                        .blendMode(.difference)
                                }
                            }
                        }
                        .compositingGroup()
                        .luminanceToAlpha()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal)
            .environment(\.layoutDirection, .leftToRight)
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Ball moving across the track once per minute")
        }
    }

    private func gate(_ index: Int, slot: CGFloat) -> some View {
        // Hold the leftmost frame through 59 s, then advance at 1/30 s
        // intervals. The gate at exactly 60 s returns the ball to the left.
        let lead = Double(Self.frameCount - 1 - index) / Double(Self.frameCount)
        let start = interval.lowerBound.addingTimeInterval(-lead)
        let end = interval.upperBound.addingTimeInterval(-lead)
        let format = SystemFormatStyle.Timer(
            countingUpIn: start..<end,
            showsHours: false,
            maxPrecision: .seconds(60)
        )
        let last = index == Self.frameCount - 1
        let width = slot * CGFloat(Self.frameCount)

        // The final numeral fills one em on odd minutes and is blank on even
        // minutes. Crop its centre so edge antialiasing can't leak into the mask.
        return Text(.currentDate, format: format)
            .font(.custom("MinuteGate-Regular", fixedSize: 64))
            .foregroundStyle(.white)
            .contentTransition(.identity)
            .lineLimit(1)
            .multilineTextAlignment(.trailing)
            .frame(width: 384, height: 64, alignment: .trailing)
            .offset(x: 16)
            .frame(width: 32, height: 32, alignment: .trailing)
            .clipped()
            .scaleEffect(x: width / 32, y: slot / 32)
            .frame(width: width, height: slot)
            .mask(alignment: .leading) {
                if last {
                    HStack(spacing: 0) {
                        Color.white.frame(width: slot)
                        Spacer(minLength: 0)
                        Color.white.frame(width: slot)
                    }
                } else {
                    Color.white.frame(width: 2 * slot)
                        .offset(x: CGFloat(index) * slot)
                }
            }
    }
}
