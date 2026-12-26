import Foundation

/// Reads and writes the price field.
///
/// The field holds text, not a number: a number field hands its value over only when the user
/// leaves it, and the decimal keyboard has no return key, so a price typed just before Save could
/// be lost.
enum Price {
    static let maximum = Decimal(9_999_999)

    /// Reads a price typed with a comma or a point, such as 24,20 or 1.234,56.
    ///
    /// - Returns: The price, or nothing when the text is not one.
    static func parse(_ text: String) -> Decimal? {
        let typed = text.filter { !$0.isWhitespace && $0 != "€" }
        guard !typed.isEmpty, typed.utf8.count <= 20 else { return nil }
        guard typed.allSatisfy({ ("0"..."9").contains($0) || $0 == "," || $0 == "." }) else { return nil }

        let groups = typed.split(omittingEmptySubsequences: false) { $0 == "," || $0 == "." }
        guard groups.allSatisfy({ !$0.isEmpty }) else { return nil }

        // One or two digits after the last separator are cents; three are thousands.
        var whole = groups
        var cents = ""
        if groups.count > 1, let last = groups.last, last.count <= 2 {
            cents = String(last)
            whole.removeLast()
        }
        guard whole.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        // No thousands follow a zero: 0,999 is a slip, not 999 euros.
        guard whole.count == 1 || (whole[0].count <= 3 && !whole[0].hasPrefix("0")) else { return nil }

        let number = whole.joined() + (cents.isEmpty ? "" : "." + cents)
        guard let price = Decimal(string: number, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        return price <= maximum ? price : nil
    }

    /// Writes a price for the field, with the locale's decimal separator and no thousands separator.
    static func text(_ price: Decimal, locale: Locale = .current) -> String {
        price.formatted(.number.precision(.fractionLength(2)).grouping(.never).locale(locale))
    }
}
