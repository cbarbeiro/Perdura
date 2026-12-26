import Foundation

/// Where a receipt's photo is: saved, or still only in the form.
enum PhotoSource: Identifiable, Sendable {
    case file(URL)
    case memory(NewPhoto)

    var id: String {
        switch self {
        case .file(let url): url.lastPathComponent
        case .memory(let photo): photo.id.uuidString
        }
    }
}
