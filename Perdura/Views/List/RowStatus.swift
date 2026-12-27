import SwiftUI

/// Where a warranty stands, on one line of a row. The section's title has said the rest, so only
/// VoiceOver hears the whole sentence. Nothing at all without a warranty.
struct RowStatus: View {
    let purchase: Purchase
    let today: Day

    var body: some View {
        switch purchase.status(on: today) {
        case .noWarranty:
            EmptyView()
        case .expired(let end):
            Text("Ended on \(end.date(), format: Theme.dateFormat)")
                .foregroundStyle(.quiet)
        case .covered(let end):
            RowStrip(left: purchase.shareLeft(on: today), colour: .accentColor) {
                Text("until \(end.date(), format: Theme.dateFormat)")
                    .foregroundStyle(.quiet)
                    .accessibilityLabel(Text("Covered until \(end.date(), format: Theme.dateFormat)"))
            }
        case .endingSoon(_, daysLeft: 0):
            Text("Last day of the warranty")
                .foregroundStyle(.warning)
        case .endingSoon(_, let daysLeft):
            RowStrip(left: purchase.shareLeft(on: today), colour: .warning) {
                Text("\(daysLeft) days left")
                    .foregroundStyle(.warning)
            }
        }
    }
}
