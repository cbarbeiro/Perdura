import Foundation

/// Everything the app stores, apart from the photos themselves.
struct LibraryContents: Equatable, Codable, Sendable {
    /// The version of the stored form. Raise it when a change would confuse an older app.
    static let currentVersion = 1

    var version = currentVersion
    var areas: [Area]
    var purchases: [Purchase]

    /// Every photo the purchases refer to, in order.
    var photoIDs: [UUID] {
        purchases.flatMap(\.photoIDs)
    }
}
