import SwiftUI

/// The one field a purchase cannot do without. Its question stands in the empty field, or over it when
/// the text is so large that the field would cut it.
struct NameField: View {
    @Binding var text: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            FormField(title: "What did you buy?", prompt: "Name", text: $text)
        } else {
            // The question is the only name this field has, so it is darker than the hints of the others.
            TextField(
                "What did you buy?", text: $text, prompt: Text("What did you buy?").foregroundStyle(.quiet)
            )
            .font(.title3)
        }
    }
}
