import SwiftUI

/// Where a warranty stands, in words and with a symbol; the colour only repeats it.
struct WarrantyLabel: View {
    let status: WarrantyStatus

    var body: some View {
        Label {
            switch status {
            case .noWarranty:
                Text("No warranty")
            case .covered(let end):
                Text("Covered until \(end.date(), format: Theme.dateFormat)")
            case .endingSoon(_, daysLeft: 0):
                Text("Last day of the warranty")
            case .endingSoon(_, let daysLeft):
                Text("\(daysLeft) days left")
            case .expired(let end):
                Text("Ended on \(end.date(), format: Theme.dateFormat)")
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(colour)
        }
        .labelStyle(.compact)
    }

    private var symbol: String {
        switch status {
        case .noWarranty: "shield.slash"
        case .covered: "checkmark.shield"
        case .endingSoon: "exclamationmark.shield"
        case .expired: "xmark.shield"
        }
    }

    private var colour: Color {
        switch status {
        case .noWarranty, .expired: .secondary
        case .covered: .green
        case .endingSoon: .orange
        }
    }
}
