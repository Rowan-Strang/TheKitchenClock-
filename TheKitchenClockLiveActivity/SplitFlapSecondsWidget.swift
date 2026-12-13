import SwiftUI
import WidgetKit

struct SplitFlapSecondsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SplitFlapSecondsTest", provider: SplitFlapSecondsProvider()) { entry in
            GeometryReader { proxy in
                let height = min(proxy.size.height, proxy.size.width * 288 / 384)
                SplitFlapFace(timing: entry.timing, height: height, allowsAnimation: true,
                              isWallClock: true, showsSeconds: true)
                    .lineLimit(1)
                    .multilineTextAlignment(.center)
                    .contentTransition(.identity)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .environment(\.layoutDirection, .leftToRight)
                    .environment(\.locale, Locale(identifier: "en_US_POSIX"))
            }
            .accessibilityRepresentation {
                Text(.currentDate, format: .dateTime.second(.twoDigits)).accessibilityLabel("Seconds")
            }
            .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Split-Flap Seconds Test")
        .description("Two mechanical flaps turn every second.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(false)
    }
}
