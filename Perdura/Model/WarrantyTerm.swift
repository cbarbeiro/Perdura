import Foundation

/// The choices of warranty the form offers.
enum WarrantyTerm: Hashable, CaseIterable, Identifiable, Sendable {
    case threeYears
    case twoYears
    case eighteenMonths
    case oneYear
    case fiveYears
    /// The last day, picked by the user.
    case otherDate
    case noWarranty

    var id: Self { self }

    /// The choice that matches a stored warranty. A length that is not offered becomes a date.
    init(_ warranty: Warranty) {
        switch warranty {
        case .noWarranty: self = .noWarranty
        case .until: self = .otherDate
        case .months(let months): self = Self.allCases.first { $0.months == months } ?? .otherDate
        }
    }

    /// The length in months, for the choices that have one.
    var months: Int? {
        switch self {
        case .threeYears: Warranty.legalMonths
        case .twoYears: 24
        case .eighteenMonths: 18
        case .oneYear: 12
        case .fiveYears: 60
        case .otherDate, .noWarranty: nil
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .threeYears: "3 years"
        case .twoYears: "2 years"
        case .eighteenMonths: "18 months"
        case .oneYear: "1 year"
        case .fiveYears: "5 years"
        case .otherDate: "Until a date"
        case .noWarranty: "No warranty"
        }
    }
}
