import Foundation

/// Anchors are fractions of the card size. Each emoji makes one orbit per loop.
struct WallpaperPlane {
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    let phase: Double
    let scale: CGFloat
    let rotation: Double
    let opacity: Double
    let blur: CGFloat

    // Keep the centre clear for the countdown.
    static let layout: [WallpaperPlane] = [
        .init(x: 0.07, y: 0.17, radius: 10, phase: 0.2, scale: 2.35, rotation: -28, opacity: 0.38, blur: 1.2),
        .init(x: 0.30, y: 0.14, radius: 8, phase: 1.6, scale: 0.65, rotation: 65, opacity: 0.22, blur: 2.1),
        .init(x: 0.54, y: 0.14, radius: 14, phase: 3.5, scale: 1.20, rotation: 14, opacity: 0.31, blur: 1.5),
        .init(x: 0.15, y: 0.50, radius: 13, phase: 4.7, scale: 0.86, rotation: -76, opacity: 0.27, blur: 1.8),
        .init(x: 0.81, y: 0.16, radius: 11, phase: 2.3, scale: 2.85, rotation: 43, opacity: 0.47, blur: 0.8),
        .init(x: 0.48, y: 0.85, radius: 9, phase: 0.7, scale: 0.76, rotation: 123, opacity: 0.24, blur: 2.4),
        .init(x: 0.89, y: 0.56, radius: 12, phase: 5.6, scale: 1.65, rotation: -11, opacity: 0.40, blur: 1.1),
        .init(x: 0.06, y: 0.86, radius: 15, phase: 3.1, scale: 1.45, rotation: 92, opacity: 0.32, blur: 1.6),
        .init(x: 0.29, y: 0.89, radius: 8, phase: 4.1, scale: 0.72, rotation: -42, opacity: 0.20, blur: 2.6),
        .init(x: 0.69, y: 0.90, radius: 16, phase: 1.3, scale: 3.20, rotation: -104, opacity: 0.35, blur: 1.9)
    ]
}
