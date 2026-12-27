import SwiftUI

/// A strip of receipt paper: round at the top, torn at the bottom like the one in the app's logo.
struct TornSlip: Shape {
    var radius = Theme.cardRadius
    var depth = Theme.tearDepth

    /// The logo's teeth are 20 wide for 15 of depth.
    private static let toothRatio = 20.0 / 15

    func path(in rect: CGRect) -> Path {
        let depth = min(depth, rect.height / 2)
        let radius = min(radius, rect.width / 2, rect.height - depth)
        // Whole teeth only, stretched a little to fit: the logo's paper ends in whole ones too.
        let count = max(1, Int((rect.width / (depth * Self.toothRatio)).rounded()))
        let tooth = rect.width / Double(count)
        let base = rect.maxY - depth

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: base))
        path.addArc(
            tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.midX, y: rect.minY),
            radius: radius
        )
        path.addArc(
            tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: base),
            radius: radius
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: base))
        for index in (0..<count).reversed() {
            let start = rect.minX + Double(index) * tooth
            path.addLine(to: CGPoint(x: start + tooth / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: start, y: base))
        }
        path.closeSubpath()
        return path
    }
}
