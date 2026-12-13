import CoreText
import SwiftUI

/// Draws individual digits from the fonts shared with the Live Activity.
struct SplitFlapArtwork: View {
    let minutes: Int
    var frame: Int?

    private static let width: CGFloat = 840
    private static let height: CGFloat = 288
    private static let digitPositions: [CGFloat] = [0, 192, 456, 648]
    private static let colonPosition: CGFloat = 384
    private static let faceFont = CTFontCreateWithName("SplitFlap-Regular" as CFString, height, nil)
    private static let bladeFonts = SplitFlapPlayback.lockScreen.poses.map {
        CTFontCreateWithName("FlapBlade\($0)-Regular" as CFString, height, nil)
    }

    var body: some View {
        let before = digits(for: minutes)
        let after = digits(for: max(0, minutes - 1))
        let landingFrame = SplitFlapPlayback.lockScreen.landingFrame
        Canvas { graphics, size in
            graphics.withCGContext { context in
                context.translateBy(x: 0, y: size.height)
                context.scaleBy(x: size.width / Self.width, y: -size.height / Self.height)

                let face = frame.map { $0 > landingFrame } == true ? after : before
                for (index, digit) in face.enumerated() {
                    draw("digit\(digit)", font: Self.faceFont, x: Self.digitPositions[index], in: context)
                }
                draw("colon", font: Self.faceFont, x: Self.colonPosition, in: context)

                guard let frame else {
                    return
                }

                for index in before.indices where before[index] != after[index] {
                    let x = Self.digitPositions[index]
                    draw("tile\(after[index])", font: Self.bladeFonts[0], x: x, in: context)
                    let digit = frame <= landingFrame ? before[index] : after[index]
                    draw("tile\(digit)", font: Self.bladeFonts[frame], x: x, in: context)
                }
            }
        }
        .aspectRatio(Self.width / Self.height, contentMode: .fit)
    }

    private func digits(for minutes: Int) -> [Int] {
        let (hours, minutesInHour) = minutes.quotientAndRemainder(dividingBy: 60)
        return [(hours / 10) % 10, hours % 10, minutesInHour / 10, minutesInHour % 10]
    }

    private func draw(_ name: String, font: CTFont, x: CGFloat, in context: CGContext) {
        var glyph = CTFontGetGlyphWithName(font, name as CFString)
        var position = CGPoint(x: x, y: CTFontGetDescent(font))
        CTFontDrawGlyphs(font, &glyph, &position, 1, context)
    }
}
