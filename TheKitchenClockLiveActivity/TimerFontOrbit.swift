import SwiftUI

struct TimerFontOrbit: View {
    let interval: Range<Date>

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        GeometryReader { geometry in
            if reduceMotion || isLuminanceReduced {
                EmojiWallpaperFrame(angle: 0, bounds: geometry.size)
            } else {
                // The timer selects one complete wallpaper layout per minute.
                ZStack {
                    ForEach(0..<TimerFontColumnMask.positionCount, id: \.self) { index in
                        let angle = 2 * Double.pi * Double(index) / Double(TimerFontColumnMask.positionCount)
                        EmojiWallpaperFrame(angle: angle, bounds: geometry.size)
                            .mask {
                                TimerFontColumnMask(interval: interval, bounds: geometry.size, column: index)
                            }
                    }
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .clipped()
        .accessibilityHidden(true)
    }
}
