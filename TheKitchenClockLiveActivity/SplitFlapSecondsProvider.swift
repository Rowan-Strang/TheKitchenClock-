import WidgetKit

struct SplitFlapSecondsProvider: TimelineProvider {
    struct Entry: TimelineEntry {
        let date: Date
        let timing: SplitFlapTiming

        init(date: Date) {
            self.date = date
            // Start in the past on an even second so every shutter is already
            // running on the wall-clock phase, including during the first flip.
            let minute = (date.timeIntervalSinceReferenceDate / 60).rounded(.down)
            let start = Date(timeIntervalSinceReferenceDate: (minute - 1) * 60)
            timing = SplitFlapTiming(start: start, deadline: start.addingTimeInterval(7 * 86_400))
        }
    }

    func placeholder(in context: Context) -> Entry { Entry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date.now
        completion(Timeline(entries: [Entry(date: now)], policy: .after(now.addingTimeInterval(86_400))))
    }
}
