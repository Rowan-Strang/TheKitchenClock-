/// Index zero is the fixed upper leaf. Each subsequent pose occupies one slot.
nonisolated struct SplitFlapPlayback {
    let poses: [Int]
    let landingFrame: Int
    let framesPerSecond: Double

    static let lockScreen = Self(poses: Array(0...40), landingFrame: 30, framesPerSecond: 60)
    static let expanded = Self(poses: Array(stride(from: 0, through: 40, by: 2)), landingFrame: 15, framesPerSecond: 30)

    // Spend eight slots on the fall, then show the rebound and the seated face.
    static let compact = Self(
        poses: [0, 6, 10, 14, 18, 20, 23, 26, 30, 35, 40],
        landingFrame: 8,
        framesPerSecond: 20
    )
}
