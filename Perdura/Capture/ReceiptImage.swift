import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// Prepares receipt photos: a sensible size, one format and nothing hidden in them.
enum ReceiptImage {
    enum Problem: Error {
        case tooLarge
        case notAnImage
    }

    /// The largest file accepted, in bytes.
    static let maximumInput = 60_000_000
    /// The most pixels accepted: a small file can unfold into a picture that fills the memory. Twice
    /// what an iPhone's camera takes.
    static let maximumPixels = 100_000_000
    /// The longest side of a stored photo, in pixels: enough to read small print.
    static let longestSide = 2_400
    /// The longest side of the copy in which an invoice's code is looked for.
    static let longestSideForCode = 4_096
    static let quality = 0.7

    /// Turns any picture into the JPEG the app stores. Only the pixels are kept, so the place, the
    /// time and the camera that a photo carries are left behind.
    @concurrent
    static func prepared(from data: Data) async throws -> Data {
        let picture = try bounded(data, longestSide: longestSide)

        let output = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil
            )
        else { throw Problem.notAnImage }
        let options = [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
        CGImageDestinationAddImage(destination, picture, options)
        guard CGImageDestinationFinalize(destination) else { throw Problem.notAnImage }
        return output as Data
    }

    /// Opens a picture from outside the app at no more than a given size, refusing one that is too
    /// large before any of it is unfolded.
    static func bounded(_ data: Data, longestSide: Int) throws -> CGImage {
        guard data.count <= maximumInput else { throw Problem.tooLarge }
        guard
            let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
            let details = CGImageSourceCopyPropertiesAtIndex(source, 0, sourceOptions) as? [CFString: Any],
            let width = details[kCGImagePropertyPixelWidth] as? Int,
            let height = details[kCGImagePropertyPixelHeight] as? Int,
            width > 0, height > 0
        else { throw Problem.notAnImage }
        guard width <= maximumPixels / height else { throw Problem.tooLarge }
        guard let picture = scaled(source, longestSide: longestSide) else { throw Problem.notAnImage }
        return picture
    }

    /// Reads a stored photo at no more than a given size, or nothing when it cannot be read.
    @concurrent
    static func load(_ url: URL, longestSide: Int) async -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else { return nil }
        return scaled(source, longestSide: longestSide).map { UIImage(cgImage: $0) }
    }

    /// Reads a photo still in memory at no more than a given size.
    @concurrent
    static func load(_ data: Data, longestSide: Int) async -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        return scaled(source, longestSide: longestSide).map { UIImage(cgImage: $0) }
    }

    private static var sourceOptions: CFDictionary {
        [kCGImageSourceShouldCache: false] as CFDictionary
    }

    /// Decodes the picture straight to the size needed, turned the right way up, so that a huge one
    /// never has to fit in memory.
    private static func scaled(_ source: CGImageSource, longestSide: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
