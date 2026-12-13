import AppIntents
import WidgetKit

struct SplitFlapWidgetConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Split-Flap Clock"

    @Parameter(title: "Display Mode", default: .allInOne)
    var mode: SplitFlapWidgetMode

    @Parameter(title: "Offset", default: false)
    var offsetEnabled: Bool

    static var parameterSummary: some ParameterSummary {
        When(widgetFamily: .equalTo, .systemSmall) {
            When(\.$mode, .equalTo, .allInOne) {
                Summary { \.$mode }
            } otherwise: {
                Summary {
                    \.$mode
                    \.$offsetEnabled
                }
            }
        } otherwise: {
            Summary()
        }
    }
}
