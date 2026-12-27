import SwiftUI

/// The time left as a till would print it: a large number and its unit.
struct SlipNumber: View {
    let time: TimeLeft

    @ScaledMetric(relativeTo: .largeTitle) private var size = Theme.numberSize

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.compactSpacing) {
            Text(time.count, format: .number.grouping(.never))
                .font(.system(size: size, weight: .semibold, design: .monospaced))
                .contentTransition(.numericText(value: Double(time.count)))
                .lineLimit(1)
                .minimumScaleFactor(Theme.numberMinimumScale)
            unit
                .font(.title3)
        }
        .accessibilityElement(children: .combine)
    }

    private var unit: Text {
        switch time {
        case .days(1): Text("day left")
        case .days: Text("days left")
        case .months(1): Text("month left")
        case .months: Text("months left")
        }
    }
}
