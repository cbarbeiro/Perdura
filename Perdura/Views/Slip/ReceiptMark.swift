import SwiftUI

/// The receipt of the app's logo: a P torn at the foot, with a tick cut out of it.
///
/// The same measures as `design/make-app-icon.py`, on a grid of 140 by 200.
struct ReceiptMark: Shape {
    static let grid = CGSize(width: 140, height: 200)

    func path(in rect: CGRect) -> Path {
        var paper = Path()
        paper.move(to: CGPoint(x: 0, y: 185))
        paper.addArc(tangent1End: .zero, tangent2End: CGPoint(x: 77, y: 0), radius: 16)
        paper.addArc(
            center: CGPoint(x: 77, y: 63), radius: 63, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false
        )
        paper.addLine(to: CGPoint(x: 60, y: 126))
        paper.addLine(to: CGPoint(x: 60, y: 185))
        for start in [40.0, 20, 0] {
            paper.addLine(to: CGPoint(x: start + 10, y: 200))
            paper.addLine(to: CGPoint(x: start, y: 185))
        }
        paper.closeSubpath()

        var tick = Path()
        tick.addLines([CGPoint(x: 41, y: 65), CGPoint(x: 62, y: 86), CGPoint(x: 100, y: 42)])
        let cut = tick.strokedPath(StrokeStyle(lineWidth: 20, lineCap: .round, lineJoin: .round))

        let scale = min(rect.width / Self.grid.width, rect.height / Self.grid.height)
        let place = CGAffineTransform(
            translationX: rect.midX - Self.grid.width * scale / 2, y: rect.midY - Self.grid.height * scale / 2
        )
        .scaledBy(x: scale, y: scale)
        return paper.subtracting(cut).applying(place)
    }
}
