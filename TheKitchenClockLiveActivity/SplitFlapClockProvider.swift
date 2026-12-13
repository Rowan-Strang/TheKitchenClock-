import WidgetKit

struct SplitFlapClockProvider: AppIntentTimelineProvider {
    typealias Intent = SplitFlapWidgetConfiguration

    struct Entry: TimelineEntry {
        let date: Date
        let mode: SplitFlapWidgetMode
        let offsetEnabled: Bool
    }

    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, mode: .allInOne, offsetEnabled: false)
    }

    func snapshot(for configuration: Intent, in context: Context) async -> Entry {
        Entry(date: .now, mode: context.family == .systemSmall ? configuration.mode : .allInOne, offsetEnabled: configuration.offsetEnabled)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry> {
        let now = Date.now
        let calendar = Calendar.current
        // Anchor the live minute counter in local time. Supply tomorrow's entry
        // ahead of time so the midnight rollover can run during a late reload.
        let midnight = calendar.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(86_400)
        let horizon = calendar.dateInterval(of: .day, for: midnight)?.end ?? midnight.addingTimeInterval(86_400)
        var dates: Set<Date> = [now, midnight]
        if let shift = calendar.timeZone.nextDaylightSavingTimeTransition(after: now), shift < horizon {
            dates.insert(shift)
        }
        let mode: SplitFlapWidgetMode = context.family == .systemSmall ? configuration.mode : .allInOne
        let entries = dates.sorted().map { Entry(date: $0, mode: mode, offsetEnabled: configuration.offsetEnabled) }
        return Timeline(entries: entries, policy: .after(midnight))
    }
}
