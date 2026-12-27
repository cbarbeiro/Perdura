import Foundation

/// Writes a day as the system's date pickers do: "6 Oct 2028" in English, "06/10/2028" in Portuguese.
///
/// The system's own short style drops the zero in Portuguese, so the same day would be written in two
/// ways in one form.
struct ShortDate: FormatStyle {
    private var locale = Locale.autoupdatingCurrent

    func locale(_ locale: Locale) -> ShortDate {
        var copy = self
        copy.locale = locale
        return copy
    }

    func format(_ value: Date) -> String {
        let isPortuguese = locale.language.languageCode == .portuguese
        let style = Date.FormatStyle.dateTime
            .day(isPortuguese ? .twoDigits : .defaultDigits)
            .month(.abbreviated)
            .year()
        return value.formatted(style.locale(locale))
    }
}
