import Foundation

/// What the app takes from the QR code on a Portuguese invoice.
///
/// The code is text from outside, so everything about it is checked: its length, its form and each
/// value. It is never opened as a link. The buyer's tax number (field B) is dropped on reading, and
/// the text itself is not kept.
struct FiscalCode: Hashable, Sendable {
    /// The shop's tax number (field A).
    let shopTaxID: String
    /// The invoice's date (field F).
    let day: Day
    /// The invoice's number (field G).
    let documentNumber: String
    /// The invoice's unique code (field H), when it has one: older invoices carry a zero there.
    let atcud: String?
    /// The invoice's total with tax, in euros (field O).
    let total: Decimal

    /// Longer than any real code; anything above it is refused unread.
    static let maximumLength = 1_000

    /// Reads a code, or gives nothing when the text is not the code of a Portuguese invoice.
    init?(payload: String) {
        guard payload.utf8.count <= Self.maximumLength else { return nil }

        // Fields are joined by asterisks, each a short code, a colon and a value.
        var fields: [String: String] = [:]
        for part in payload.split(separator: "*") {
            guard let colon = part.firstIndex(of: ":") else { return nil }
            let code = String(part[..<colon])
            guard Self.isFieldCode(code), fields[code] == nil else { return nil }
            fields[code] = code == "B" ? "" : String(part[part.index(after: colon)...])
        }

        guard
            // A credit note (type NC in field D) gives money back: nothing was bought with it.
            fields["D"] != "NC",
            let shopTaxID = fields["A"], Self.isTaxID(shopTaxID),
            let day = fields["F"].flatMap(Day.init(compact:)),
            let documentNumber = fields["G"], Self.isDocumentNumber(documentNumber),
            let total = fields["O"].flatMap(Self.amount)
        else { return nil }

        self.shopTaxID = shopTaxID
        self.day = day
        self.documentNumber = documentNumber
        atcud = fields["H"].flatMap { Self.isATCUD($0) ? $0 : nil }
        self.total = total
    }

    /// A field code is a capital letter, with a digit after it in the tax fields (I1 to K8).
    private static func isFieldCode(_ text: String) -> Bool {
        text.wholeMatch(of: /[A-Z][0-9]?/) != nil
    }

    private static func isTaxID(_ text: String) -> Bool {
        text.wholeMatch(of: /[0-9]{9}/) != nil
    }

    private static func isDocumentNumber(_ text: String) -> Bool {
        (1...80).contains(text.count)
            && text.unicodeScalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
    }

    /// A validation code of at least eight letters and digits, a hyphen and the invoice's sequence number.
    private static func isATCUD(_ text: String) -> Bool {
        text.wholeMatch(of: /[A-Z0-9]{8,20}-[0-9]{1,20}/) != nil
    }

    /// An amount the form accepts too, so that a code never fills in a price that cannot be saved.
    private static func amount(_ text: String) -> Decimal? {
        guard text.wholeMatch(of: /[0-9]{1,9}(\.[0-9]{1,2})?/) != nil,
            let amount = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")),
            amount <= Price.maximum
        else { return nil }
        return amount
    }
}
