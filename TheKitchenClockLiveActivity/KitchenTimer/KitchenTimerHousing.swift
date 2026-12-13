import SwiftUI

struct KitchenTimerHousing: View {
    let dial: KitchenTimerDial
    let scale: KitchenTimerScale

    static let cream = Color(red: 0.91, green: 0.86, blue: 0.72)
    static let ink = Color(red: 0.145, green: 0.133, blue: 0.11)
    private static let ivory = Color(red: 1, green: 0.975, blue: 0.895)
    private static let patina = Color(red: 0.74, green: 0.65, blue: 0.49)

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            drawCase(in: &context, bounds: bounds)
            drawRecess(in: &context)
            if let grain = Self.grain {
                var texture = context
                texture.opacity = 0.075
                texture.fill(Path(bounds), with: .tiledImage(grain))
            }
            context.drawLayer { layer in
                drawScale(in: &layer)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityHidden(true)
    }

    private func drawCase(in context: inout GraphicsContext, bounds: CGRect) {
        let cornerRadius = dial.cornerRadius
        let light = CGPoint(x: bounds.width * 0.43, y: 0)
        let shade = CGPoint(x: bounds.width * 0.57, y: bounds.height)
        // Keep the rounded shoulder inside the system's clipping boundary.
        context.fill(Path(bounds), with: .linearGradient(
            Gradient(colors: [Self.ivory, Self.patina, Color(red: 0.32, green: 0.25, blue: 0.15)]),
            startPoint: light, endPoint: shade
        ))
        let shoulder = Path(roundedRect: bounds.insetBy(dx: 1, dy: 1.5), cornerRadius: cornerRadius - 1)
        context.fill(shoulder, with: .linearGradient(
            Gradient(colors: [.white, Self.ivory, Self.patina, Color(red: 0.58, green: 0.47, blue: 0.31)]),
            startPoint: light, endPoint: shade
        ))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 2))
            let face = Path(roundedRect: bounds.insetBy(dx: 5, dy: 5), cornerRadius: cornerRadius - 5)
            layer.fill(face, with: .linearGradient(
                Gradient(colors: [Self.ivory, Self.cream, Self.cream, Color(red: 0.86, green: 0.79, blue: 0.64)]),
                startPoint: light, endPoint: shade
            ))
        }
    }

    private func drawRecess(in context: inout GraphicsContext) {
        let rect = dial.readout
        let window = Path(roundedRect: rect, cornerRadius: 16)
        let light = CGPoint(x: rect.midX - 8, y: rect.minY)
        let shade = CGPoint(x: rect.midX + 8, y: rect.maxY)
        // Reverse the highlights at the opening, with a shadow cast onto its floor.
        context.stroke(window, with: .linearGradient(
            Gradient(colors: [Self.ink.opacity(0.5), Self.patina, Self.ivory, .white]),
            startPoint: light, endPoint: shade
        ), lineWidth: 3)
        context.fill(window, with: .linearGradient(
            Gradient(colors: [Color(red: 0.79, green: 0.74, blue: 0.61), Self.cream]),
            startPoint: light, endPoint: shade
        ))
        context.drawLayer { layer in
            layer.clip(to: window)
            layer.addFilter(.blur(radius: 2.5))
            layer.stroke(window.offsetBy(dx: 1, dy: 2.5), with: .color(Self.ink.opacity(0.5)), lineWidth: 5)
        }
    }

    private func drawScale(in context: inout GraphicsContext) {
        let count = scale.tickCount
        let pitch = dial.length / CGFloat(count)
        var ticks = Path()
        var chips = Path()
        var seed: UInt32 = 1984
        for index in 0..<count {
            let value = scale.label(at: index)
            let distance = pitch * CGFloat(index)
            let mark = dial.scalePosition(at: distance, insetFromEdge: dial.tickInset)
            let width: CGFloat
            let height: CGFloat
            if let value {
                // Leave room for upright numbers at the sides and on the bends.
                let diagonal = abs(sin(2 * mark.angle.radians))
                let side = abs(sin(mark.angle.radians))
                width = 2.8
                height = 7.5 - 1.5 * diagonal - (value >= 100 ? 1.5 * side : 0)
            } else {
                width = index.isMultiple(of: 2) ? 1.7 : 1
                height = index.isMultiple(of: 2) ? 6 : 4
            }
            let transform = CGAffineTransform(translationX: mark.point.x, y: mark.point.y).rotated(by: mark.angle.radians)
            ticks.addRect(CGRect(x: -width / 2, y: 0, width: width, height: height), transform: transform)
            let subdivisions = dial.tickSubdivisions(from: distance, pitch: pitch)
            for part in 1..<subdivisions {
                let offset = pitch * CGFloat(part) / CGFloat(subdivisions)
                let fine = dial.scalePosition(at: distance + offset, insetFromEdge: dial.tickInset)
                let rotation = CGAffineTransform(translationX: fine.point.x, y: fine.point.y)
                    .rotated(by: fine.angle.radians)
                ticks.addRect(CGRect(x: -0.45, y: 0, width: 0.9, height: 3.5), transform: rotation)
            }
            let wear = Self.sample(&seed)
            if wear > 0.48 {
                let nick = CGRect(x: -width / 2, y: height * Self.sample(&seed), width: width * wear, height: 0.7)
                chips.addEllipse(in: nick, transform: transform)
            }

            if let value {
                let number = Text(verbatim: String(value))
                    .font(.system(value >= 100 ? .caption : .subheadline, weight: .heavy)
                        .width(value >= 100 ? .compressed : .condensed))
                    .foregroundStyle(Self.ink)
                let label = dial.scalePosition(at: distance, insetFromEdge: dial.numeralInset)
                context.draw(number, at: label.point)
                for _ in 0..<24 {
                    let x = label.point.x + (Self.sample(&seed) - 0.5) * 15
                    let y = label.point.y + (Self.sample(&seed) - 0.5) * 11
                    let size = 0.3 + Self.sample(&seed) * 0.85
                    chips.addEllipse(in: CGRect(x: x, y: y, width: size, height: size * 0.7))
                }
            }
        }
        context.fill(ticks, with: .color(Self.ink))
        context.blendMode = .destinationOut
        context.fill(chips, with: .color(.black.opacity(0.85)))
    }

    // Keep the grain and worn ink in identical places across activity updates.
    private static func sample(_ seed: inout UInt32) -> CGFloat {
        seed = seed &* 1_664_525 &+ 1_013_904_223
        return CGFloat(seed) / CGFloat(UInt32.max)
    }

    private static let grain: Image? = {
        let side = 128
        var seed: UInt32 = 1980
        let bytes = (0..<(side * side)).map { _ in UInt8(sample(&seed) * 255) }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(
                width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: provider,
                decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else { return nil }
        return Image(decorative: image, scale: 2)
    }()
}
