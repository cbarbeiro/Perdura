import CoreTransferable
import Foundation

/// A receipt's photo on its way out of the app, because the user shared it: a shop may ask for it.
struct SharedReceipt: Transferable {
    let url: URL
    /// What was bought: it becomes the file's name.
    let title: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .jpeg) { receipt in
            try Data(contentsOf: receipt.url)
        }
        .suggestedFileName { $0.title.replacing("/", with: "-") + ".jpg" }
    }
}
