import AppIntents

nonisolated enum SplitFlapWidgetMode: String, AppEnum {
    case allInOne
    case hours
    case minutes

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Display Mode")
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .allInOne: "All-in-one",
        .hours: "Left (HH)",
        .minutes: "Right (MM)"
    ]
}
