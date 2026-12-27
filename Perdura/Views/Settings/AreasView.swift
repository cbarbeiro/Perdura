import SwiftUI

/// The user's areas: add, rename, reorder and delete them.
struct AreasView: View {
    let library: Library

    @State private var edited: Area?
    @State private var problem: LocalizedStringResource?
    @State private var toDelete: Area?

    var body: some View {
        List {
            Section {
                ForEach(library.areas) { area in
                    Button {
                        edited = area
                    } label: {
                        Label(area.name, systemImage: area.symbol.rawValue)
                            .labelStyle(.row)
                            .symbolRenderingMode(.monochrome)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Changes the name or the symbol")
                }
                .onMove(perform: move)
                .onDelete(perform: askToDelete)
            } footer: {
                Text("Deleting an area keeps its purchases, without an area.")
                    .foregroundStyle(.quiet)
            }
            .listRowBackground(Color.surface)
        }
        .paperForm()
        .navigationTitle("Areas")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Add an area", systemImage: "plus", action: add)
            }
        }
        .sheet(item: $edited) { area in
            AreaForm(library: library, area: area)
        }
        .alert("Delete this area?", isPresented: $toDelete.isPresent, presenting: toDelete) { area in
            Button("Delete", role: .destructive) { delete(area) }
            Button("Cancel", role: .cancel) {}
        } message: { area in
            Text(area.name)
        }
        .problemAlert($problem)
    }

    private func add() {
        edited = Area(name: "", symbol: .tag)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var areas = library.areas
        areas.move(fromOffsets: source, toOffset: destination)
        attempt { try library.reorderAreas(areas) }
    }

    private func askToDelete(at offsets: IndexSet) {
        toDelete = offsets.first.map { library.areas[$0] }
    }

    private func delete(_ area: Area) {
        attempt { try library.deleteArea(area.id) }
    }

    private func attempt(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            problem = "The change could not be saved. Try again."
        }
    }
}
