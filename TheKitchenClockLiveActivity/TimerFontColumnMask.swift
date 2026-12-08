import SwiftUI

/// The elapsed minute selects one stripe in the 20-minute loop.
struct TimerFontColumnMask: View {
    // Matches the number of stripes in each ligature in make_timer_mask.py.
    static let positionCount = 20

    let interval: Range<Date>
    let bounds: CGSize
    let column: Int

    var body: some View {
        // At 100 points each 100-unit stripe of the 1000-unit font is 10 points wide.
        let size: CGFloat = 100
        let columnWidth = size / 10
        let stripWidth = CGFloat(Self.positionCount) * columnWidth
        let center = (CGFloat(column) + 0.5) * columnWidth
        let format = SystemFormatStyle.Timer(
            countingUpIn: interval,
            showsHours: false,
            maxPrecision: .seconds(1)
        )

        // Leave room for the full timer, then sample the middle half of one
        // stripe to keep neighbouring glyph edges out of the enlarged mask.
        Text(.currentDate, format: format)
            .font(.custom("TimerOrbitStepped-Regular", fixedSize: size))
            .contentTransition(.identity)
            .foregroundStyle(.white)
            .lineLimit(1)
            .multilineTextAlignment(.trailing)
            .frame(width: stripWidth * 2, height: size, alignment: .trailing)
            .frame(width: stripWidth, height: size, alignment: .trailing)
            .offset(x: stripWidth / 2 - center)
            .frame(width: columnWidth / 2, height: size / 2)
            .clipped()
            .scaleEffect(x: bounds.width * 2 / columnWidth, y: bounds.height * 2 / size)
            .frame(width: bounds.width, height: bounds.height)
    }
}
