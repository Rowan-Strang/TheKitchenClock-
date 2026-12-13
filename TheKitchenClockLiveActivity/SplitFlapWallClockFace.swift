import SwiftUI
import WidgetKit

struct SplitFlapWallClockFace: View {
    let date: Date
    let mode: SplitFlapWidgetMode
    let offsetEnabled: Bool
    @Environment(\.widgetContentMargins) private var contentMargins

    var body: some View {
        let cycle = Locale.autoupdatingCurrent.hourCycle
        let twelveHour = cycle == .oneToTwelve || cycle == .zeroToEleven
        let localCalendar = Calendar.autoupdatingCurrent
        let timing = SplitFlapTiming(wallClockAt: date, calendar: localCalendar, twelveHour: twelveHour)

        GeometryReader { proxy in
            // Four 192-pixel digits plus a 72-pixel colon, or just two digits.
            let visibleWidth: CGFloat = mode == .allInOne ? 840 : 384
            let height = min(proxy.size.height, proxy.size.width * 288 / visibleWidth)
            SplitFlapFace(timing: timing, height: height, allowsAnimation: true, isWallClock: true)
                .multilineTextAlignment(.center)
                .frame(width: height * visibleWidth / 288, alignment: mode == .minutes ? .trailing : .leading)
                .clipped()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // The font reads ASCII minute codes in either hour cycle.
                .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        }
        .padding(mode == .hours ? .trailing : .leading, mode != .allInOne && offsetEnabled ? 8 : 0)
        .padding(mode == .allInOne ? contentMargins : EdgeInsets())
        .lineLimit(1)
        .contentTransition(.identity)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityRepresentation { Text(.currentDate, format: .dateTime.hour().minute()) }
    }
}
