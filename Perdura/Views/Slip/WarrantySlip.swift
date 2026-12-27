import SwiftUI

/// A warranty printed on a slip: how long it still has, and until when.
struct WarrantySlip: View {
    let purchase: Purchase
    let today: Day
    /// In the list the slip says whose warranty it is, and that nothing ends before it.
    var isNextInList = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        switch purchase.status(on: today) {
        case .noWarranty:
            QuietSlip(symbol: "shield.slash") { Text("No warranty") }
        case .expired(let end):
            QuietSlip(symbol: "xmark.shield") { Text("Ended on \(end.date(), format: Theme.dateFormat)") }
        case .covered(let end), .endingSoon(let end, _):
            VStack(alignment: .leading, spacing: Theme.compactSpacing) {
                if isNextInList {
                    Text(purchase.name)
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                layout {
                    if today == end {
                        Text("Last day of the warranty")
                            .font(.title)
                            .fontWeight(.semibold)
                    } else {
                        SlipNumber(time: TimeLeft(from: today, until: end))
                    }
                    VStack(alignment: .leading, spacing: Theme.compactSpacing) {
                        TimeStrip(
                            left: purchase.shareLeft(on: today), height: Theme.slipStripHeight,
                            colour: isEndingSoon ? .slipWarning : .white, track: .white.opacity(Theme.slipTrackOpacity)
                        )
                        .padding(.bottom, Theme.smallSpacing)
                        Label {
                            if isEndingSoon {
                                Text("Ends on \(end.date(), format: Theme.dateFormat)")
                            } else if isNextInList {
                                Text("Nothing ends before \(end.date(), format: Theme.dateFormat)")
                            } else {
                                Text("Covered until \(end.date(), format: Theme.dateFormat)")
                            }
                        } icon: {
                            Image(systemName: isEndingSoon ? "exclamationmark.shield" : "checkmark.shield")
                                .foregroundStyle(isEndingSoon ? Color.slipWarning : .white)
                        }
                        .labelStyle(.compact)
                        .font(.subheadline)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .slip(.slip)
            .foregroundStyle(.white)
        }
    }

    /// On an iPhone held sideways the day stands beside the number, or it would be under the search bar.
    private var layout: AnyLayout {
        verticalSizeClass == .compact && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: Theme.largeSpacing))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.compactSpacing))
    }

    private var isEndingSoon: Bool {
        if case .endingSoon = purchase.status(on: today) { true } else { false }
    }
}
