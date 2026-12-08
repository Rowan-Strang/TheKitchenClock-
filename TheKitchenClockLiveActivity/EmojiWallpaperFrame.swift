import SwiftUI

struct EmojiWallpaperFrame: View {
    let angle: Double
    let bounds: CGSize

    var body: some View {
        let grapes = Text(verbatim: "🍇").font(.largeTitle)
        ZStack {
            ForEach(WallpaperPlane.layout.enumerated(), id: \.offset) { index, item in
                let phase = item.phase + (index.isMultiple(of: 2) ? angle : -angle)
                let drift = sin(phase)
                let depth = cos(phase)
                grapes
                    .scaleEffect(item.scale * (1 + 0.08 * depth))
                    .rotationEffect(.degrees(item.rotation + 14 * drift))
                    .opacity(item.opacity * (1 + 0.12 * depth))
                    .blur(radius: (item.blur + 1.6) * (1 - 0.18 * depth))
                    .position(
                        x: bounds.width * item.x + item.radius * depth,
                        y: bounds.height * item.y + item.radius * drift
                    )
            }
        }
        .frame(width: bounds.width, height: bounds.height)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
