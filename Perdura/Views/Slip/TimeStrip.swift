import SwiftUI

/// The time a warranty has left, as a strip with the past torn off.
struct TimeStrip: View {
    let left: Double
    let height: Double
    let colour: Color
    let track: Color

    var body: some View {
        TornStrip(left: left)
            .fill(colour)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(track, in: .rect(cornerRadius: height / 4))
            .accessibilityElement()
            .accessibilityLabel("Time passed")
            .accessibilityValue(Text(1 - left, format: .percent.precision(.fractionLength(0))))
    }
}
