import SwiftUI

struct CountdownBevel: ViewModifier {
    var usesLightPalette = false
    var scale: CGFloat = 1

    func body(content: Content) -> some View {
        let highlight = usesLightPalette
            ? Color(red: 0.92, green: 0.88, blue: 0.79)
            : Color(red: 1, green: 0.95, blue: 0.70)
        let shadow = usesLightPalette
            ? Color(red: 0.56, green: 0.60, blue: 0.66)
            : Color(white: 0.50)

        ZStack {
            content
                .foregroundStyle(shadow)
                .offset(x: 3 * scale, y: 3 * scale)
                .accessibilityHidden(true)

            content
                .foregroundStyle(highlight)
                .offset(x: -scale, y: -scale)
                .accessibilityHidden(true)

            content
                .foregroundStyle(usesLightPalette ? Color(white: 0.12) : .white)
        }
    }
}
