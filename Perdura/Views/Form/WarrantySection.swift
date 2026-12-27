import SwiftUI

/// The dates and the warranty that follows from them.
struct WarrantySection: View {
    @Bindable var draft: PurchaseDraft

    var body: some View {
        Section {
            DatePicker("Bought on", selection: $draft.purchasedOn, in: Day.selectable, displayedComponents: .date)
            Toggle("Arrived on another day", isOn: $draft.arrivedLater)
                .tint(Theme.buttonFill)
            if draft.arrivedLater {
                DatePicker(
                    "Delivered on", selection: $draft.deliveredOn, in: sincePurchase, displayedComponents: .date
                )
            }
            Picker("Warranty", selection: $draft.term) {
                ForEach(WarrantyTerm.allCases) { term in
                    Text(term.title).tag(term)
                }
            }
            // The value chosen; the system's own grey is too faint on white.
            .tint(Color.quiet)
            if draft.term == .otherDate {
                DatePicker(
                    "Last day covered", selection: $draft.endsOn, in: sincePurchase, displayedComponents: .date
                )
            } else if let end = draft.purchase.warrantyEnd {
                LabeledContent("Last day covered") {
                    Text(end.date(), format: Theme.dateFormat)
                        .foregroundStyle(.quiet)
                }
            }
        } header: {
            Text("Warranty")
        } footer: {
            Text("In Portugal, new goods have 3 years of warranty from the day they arrive. Used goods can have 18 months, when that was agreed.")
                .foregroundStyle(.quiet)
        }
    }

    /// From the day of the purchase to the last day the app accepts.
    private var sincePurchase: ClosedRange<Date> {
        draft.purchasedOn...max(draft.purchasedOn, Day.selectable.upperBound)
    }
}
