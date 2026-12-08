import SwiftUI

/// The last minute and second fields form one bitmap glyph in make_gradient_clock.py.
struct GradientClockBackground: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let interval: Range<Date>

    var body: some View {
        if isLuminanceReduced {
            // The gradient font only recognises numeric seconds, never placeholders.
            Color.black
        } else {
            let format = SystemFormatStyle.Timer(
                countingUpIn: interval,
                showsHours: false,
                maxPrecision: .seconds(1)
            )
            // Overscan the 160-point card and keep the final glyph centred even
            // when the elapsed timer gains a blank hundreds-of-minutes digit.
            let height: CGFloat = 192
            let width = height * 384 / 144
            Text(.currentDate, format: format)
                .font(.custom("GradientClock-Regular", fixedSize: height))
                .contentTransition(.identity)
                .lineLimit(1)
                .multilineTextAlignment(.trailing)
                .frame(width: width * 2, height: height, alignment: .trailing)
                .frame(width: width, height: height, alignment: .trailing)
                .environment(\.layoutDirection, .leftToRight)
                .environment(\.locale, Locale(identifier: "en_US_POSIX"))
                .accessibilityHidden(true)
        }
    }
}
