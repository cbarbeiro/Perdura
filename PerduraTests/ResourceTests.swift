import Foundation
import Testing
import UIKit

@testable import Perdura

/// The translations, the permission texts and the symbols: what the compiler does not check.
struct ResourceTests {
    /// The app's source folder.
    private let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Perdura")

    private func portuguese() throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: "pt-PT", ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    @Test
    func speaksPortuguese() throws {
        let bundle = try portuguese()
        let locale = Locale(identifier: "pt-PT")
        #expect(String(localized: "Save", bundle: bundle, locale: locale) == "Guardar")
        #expect(String(localized: "\(1) days left", bundle: bundle, locale: locale) == "Falta 1 dia")
        #expect(String(localized: "\(12) days left", bundle: bundle, locale: locale) == "Faltam 12 dias")
    }

    @Test(arguments: ["Localizable", "InfoPlist"])
    func everyTextHasPortuguese(table: String) throws {
        let data = try Data(contentsOf: sources.appending(path: "\(table).xcstrings"))
        let catalogue = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let texts = try #require(catalogue["strings"] as? [String: [String: Any]])
        #expect(!texts.isEmpty)
        for (text, entry) in texts {
            let translations = entry["localizations"] as? [String: Any]
            #expect(translations?["pt-PT"] != nil, "\(text)")
        }
    }

    @Test
    func countsInEnglish() {
        let locale = Locale(identifier: "en_GB")
        #expect(String(localized: "\(1) days left", locale: locale) == "1 day left")
        #expect(String(localized: "\(12) days left", locale: locale) == "12 days left")
    }

    @Test(arguments: ["NSCameraUsageDescription", "NSFaceIDUsageDescription"])
    func saysWhyItAsksForPermission(key: String) throws {
        let english = try #require(Bundle.main.object(forInfoDictionaryKey: key) as? String)
        let translated = try portuguese().localizedString(forKey: key, value: nil, table: "InfoPlist")
        #expect(!english.isEmpty)
        #expect(translated != key)
        #expect(translated != english)
    }

    @Test
    func everySymbolExists() throws {
        for symbol in AreaSymbol.allCases {
            #expect(UIImage(systemName: symbol.rawValue) != nil, "\(symbol.rawValue)")
        }
        for way in CaptureWay.allCases {
            #expect(UIImage(systemName: way.symbol) != nil, "\(way.symbol)")
        }
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        var count = 0
        for case let file as URL in files where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: /(?:systemImage|systemName): "([a-z0-9.]+)"/) {
                count += 1
                #expect(UIImage(systemName: String(match.output.1)) != nil, "\(match.output.1)")
            }
            for match in text.matches(of: /"([a-z]+\.shield|shield\.[a-z]+)"/) {
                count += 1
                #expect(UIImage(systemName: String(match.output.1)) != nil, "\(match.output.1)")
            }
        }
        #expect(count > 20)
    }
}
