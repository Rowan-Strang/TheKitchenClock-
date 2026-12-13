import SwiftUI
import WidgetKit

struct SplitFlapClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "SplitFlapWallClock",
            intent: SplitFlapWidgetConfiguration.self,
            provider: SplitFlapClockProvider()
        ) { entry in
            SplitFlapWallClockFace(date: entry.date, mode: entry.mode, offsetEnabled: entry.offsetEnabled)
                .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Split-Flap Clock")
        .description("A clock with mechanical flaps that turn each minute.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(false)
    }
}
