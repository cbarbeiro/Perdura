import Foundation

/// A photo added in the form, already prepared but not saved yet.
struct NewPhoto: Identifiable, Hashable, Sendable {
    let id = UUID()
    let data: Data
}
