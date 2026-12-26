import Foundation
import ImageIO
import Testing
import UIKit
import UniformTypeIdentifiers

@testable import Perdura

struct ReceiptImageTests {
    /// A photo that says where, when and with what it was taken, and is stored on its side.
    private func photoWithHiddenDetails() throws -> Data {
        let source = try #require(CGImageSourceCreateWithData(TestSupport.plainPhoto() as CFData, nil))
        let picture = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        )
        let details: [CFString: Any] = [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [
                kCGImagePropertyGPSLatitude: 38.7, kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 9.1, kCGImagePropertyGPSLongitudeRef: "W",
            ] as [CFString: Any],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFModel: "Made-up camera"],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:03:01 10:00:00"],
        ]
        CGImageDestinationAddImage(destination, picture, details as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }

    private func details(of data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test
    func leavesThePlaceTimeAndCameraBehind() async throws {
        let original = try photoWithHiddenDetails()
        #expect(try details(of: original)[kCGImagePropertyGPSDictionary] != nil)

        let prepared = try await ReceiptImage.prepared(from: original)
        let kept = try details(of: prepared)
        #expect(kept[kCGImagePropertyGPSDictionary] == nil)
        let tiff = kept[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        #expect(tiff?[kCGImagePropertyTIFFModel] == nil)
        let exif = kept[kCGImagePropertyExifDictionary] as? [CFString: Any]
        #expect(exif?[kCGImagePropertyExifDateTimeOriginal] == nil)
        #expect(prepared.range(of: Data("Made-up camera".utf8)) == nil)
    }

    @Test
    func turnsThePictureTheRightWayUp() async throws {
        let prepared = try await ReceiptImage.prepared(from: photoWithHiddenDetails())
        let picture = try #require(UIImage(data: prepared))
        // The original is 60 by 90 pixels, stored on its side.
        #expect(picture.size == CGSize(width: 90, height: 60))
    }

    @Test
    func makesHugePicturesSmaller() async throws {
        let prepared = try await ReceiptImage.prepared(from: TestSupport.plainPhoto(width: 1_500, height: 4_000))
        let picture = try #require(UIImage(data: prepared))
        #expect(picture.size == CGSize(width: 900, height: 2_400))
    }

    @Test
    func refusesWhatIsNotAPicture() async {
        await #expect(throws: ReceiptImage.Problem.notAnImage) {
            try await ReceiptImage.prepared(from: Data("not a picture".utf8))
        }
        await #expect(throws: ReceiptImage.Problem.tooLarge) {
            try await ReceiptImage.prepared(from: Data(count: ReceiptImage.maximumInput + 1))
        }
    }

    @Test
    func findsTheCodeInAPhoto() async {
        let code = await ReceiptCodeReader.fiscalCode(in: TestSupport.photo(ofCode: TestSupport.invoicePayload))
        #expect(code == FiscalCode(payload: TestSupport.invoicePayload))
    }

    @Test
    func ignoresOtherCodes() async {
        #expect(await ReceiptCodeReader.fiscalCode(in: TestSupport.photo(ofCode: "https://example.com")) == nil)
        #expect(await ReceiptCodeReader.fiscalCode(in: TestSupport.plainPhoto()) == nil)
    }
}
