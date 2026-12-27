import SwiftUI

/// The name and the symbol of one area, new or saved.
struct AreaForm: View {
    let library: Library
    @State var area: Area

    @Environment(\.dismiss) private var dismiss
    @State private var problem: LocalizedStringResource?

    private let columns = [GridItem(.adaptive(minimum: Theme.touchSide + Theme.spacing))]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $area.name)
                    .font(.title3)
                    .listRowBackground(Color.surface)
                Section("Symbol") {
                    LazyVGrid(columns: columns) {
                        ForEach(AreaSymbol.allCases) { symbol in
                            Button {
                                area.symbol = symbol
                            } label: {
                                Image(systemName: symbol.rawValue)
                                    .symbolRenderingMode(.monochrome)
                                    .font(.title3)
                                    // Larger, the symbol would outgrow the circle that marks it.
                                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                    .frame(width: Theme.touchSide, height: Theme.touchSide)
                                    .foregroundStyle(area.symbol == symbol ? Color.white : Color.primary)
                                    .background(area.symbol == symbol ? Color.slip : Color.clear, in: .circle)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(symbol.title))
                            .accessibilityAddTraits(area.symbol == symbol ? .isSelected : [])
                        }
                    }
                }
                .listRowBackground(Color.surface)
            }
            .paperForm()
            .navigationTitle("Area")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .tint(Theme.buttonFill)
                        .disabled(area.name.trimmed.isEmpty)
                }
            }
        }
        .problemAlert($problem)
    }

    private func close() {
        dismiss()
    }

    private func save() {
        area.name = area.name.trimmed
        do {
            try library.save(area)
            dismiss()
        } catch {
            problem = "The change could not be saved. Try again."
        }
    }
}
