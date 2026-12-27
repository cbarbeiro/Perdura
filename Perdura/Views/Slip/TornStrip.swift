import SwiftUI

/// What is left of a strip once the time that has passed is torn off its left side.
struct TornStrip: Shape {
    /// The share that is left, from 0 to 1.
    var left: Double

    var animatableData: Double {
        get { left }
        set { left = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let radius = rect.height / 4
        // Whole, it has nothing torn; nearly gone, it stays wide enough to be seen.
        guard left < 1 else { return Path(roundedRect: rect, cornerRadius: radius) }
        let depth = rect.height / 3
        let width = max(rect.width * max(left, 0), rect.height)
        let edge = rect.maxX - width

        var path = Path()
        path.move(to: CGPoint(x: edge, y: rect.minY))
        path.addArc(
            tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.midY),
            radius: radius
        )
        path.addArc(
            tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: edge, y: rect.maxY),
            radius: radius
        )
        path.addLine(to: CGPoint(x: edge, y: rect.maxY))
        path.addLine(to: CGPoint(x: edge + depth, y: rect.minY + rect.height * 0.75))
        path.addLine(to: CGPoint(x: edge, y: rect.midY))
        path.addLine(to: CGPoint(x: edge + depth, y: rect.minY + rect.height * 0.25))
        path.closeSubpath()
        return path
    }
}
