import SwiftUI

struct AirplaneFlightLayout: Layout {
    let spriteSize: CGFloat
    var includesEndpoints = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let size = proposal.replacingUnspecifiedDimensions(by: CGSize(width: spriteSize, height: spriteSize))
        return CGSize(
            width: size.width.isFinite ? size.width : spriteSize,
            height: size.height.isFinite ? size.height : spriteSize
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let travel = max(0, bounds.width - spriteSize)
        let startX = bounds.midX - travel / 2
        // The progress-bar flight supplies its sharp endpoints as separate overlays.
        let inset = includesEndpoints ? 0 : 1
        let steps = CGFloat(max(1, subviews.count - 1 + 2 * inset))
        let spriteProposal = ProposedViewSize(width: spriteSize, height: spriteSize)

        for (index, subview) in subviews.enumerated() {
            let x = startX + travel * CGFloat(index + inset) / steps
            subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .center, proposal: spriteProposal)
        }
        AirplaneLiveActivityAttributes.logger.notice("Widget placed \(subviews.count, privacy: .public) moving airplane positions")
    }
}
