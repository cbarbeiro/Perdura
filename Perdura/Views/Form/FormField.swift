import SwiftUI

/// A field that keeps its title beside it once it is filled in, or over it when the text is very large.
struct FormField: View {
    let title: LocalizedStringResource
    /// What an empty field says.
    var prompt: LocalizedStringResource = "Optional"
    @Binding var text: String
    /// What follows the value, such as a currency.
    var unit = ""

    @FocusState private var isFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        layout {
            Text(title)
                .contentShape(.rect)
                .onTapGesture(perform: focus)
                // The field says it.
                .accessibilityHidden(true)
            HStack(spacing: Theme.smallSpacing) {
                TextField(text: $text, prompt: Text(prompt)) { Text(title) }
                    .multilineTextAlignment(isLarge ? .leading : .trailing)
                    .focused($isFocused)
                    .accessibilityLabel(Text(title))
                if !unit.isEmpty {
                    Text(verbatim: unit)
                        .foregroundStyle(.quiet)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private var isLarge: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var layout: AnyLayout {
        isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.smallSpacing))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.cardPadding))
    }

    private func focus() {
        isFocused = true
    }
}
