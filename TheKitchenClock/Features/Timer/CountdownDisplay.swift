import SwiftUI

struct CountdownDisplay: View {
    let digits: Text
    let fontScale: CGFloat
    let accessibilityLabel: Text
    let startFeedbackTrigger: Int

    @Environment(\.colorScheme) private var colorScheme

    init(
        text: String,
        timerFormat: SystemFormatStyle.Timer? = nil,
        fontScale: CGFloat = 4,
        accessibilityLabel: String? = nil,
        startFeedbackTrigger: Int = 0
    ) {
        if let timerFormat {
            digits = Text(.currentDate, format: timerFormat)
        } else {
            digits = Text(text)
        }
        self.fontScale = fontScale
        self.accessibilityLabel = accessibilityLabel.map { Text($0) } ?? Text("\(digits) remaining")
        self.startFeedbackTrigger = startFeedbackTrigger
    }

    var body: some View {
        digits
            .font(.system(.largeTitle, design: .rounded).scaled(by: fontScale))
            .monospacedDigit()
            .bold()
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .accessibilityLabel(accessibilityLabel)
            .modifier(CountdownBevel(usesLightPalette: colorScheme == .light))
            .modifier(CountdownStartFeedback(trigger: startFeedbackTrigger))
    }
}

#Preview {
    CountdownDisplay(text: "00:30")
        .padding()
}
