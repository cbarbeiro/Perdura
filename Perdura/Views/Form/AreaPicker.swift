import SwiftUI

/// Chooses the area of a purchase. The menu shows each area's symbol, the row only the name chosen.
struct AreaPicker: View {
    let areas: [Area]
    @Binding var selection: UUID?

    var body: some View {
        Picker(selection: $selection) {
            Text("None").tag(UUID?.none)
            ForEach(areas) { area in
                Label(area.name, systemImage: area.symbol.rawValue).tag(Optional(area.id))
            }
        } label: {
            Text("Area")
        } currentValueLabel: {
            if let area = areas.first(where: { $0.id == selection }) {
                Text(area.name)
            } else {
                Text("None")
            }
        }
        // The value chosen; the system's own grey is too faint on white.
        .tint(Color.quiet)
    }
}
