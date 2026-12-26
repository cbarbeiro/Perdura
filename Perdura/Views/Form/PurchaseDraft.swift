import Foundation
import Observation

/// What the form holds until the user saves it.
@MainActor
@Observable
final class PurchaseDraft: Identifiable {
    /// How many photos one purchase can have.
    static let maximumPhotos = 10

    let id: UUID
    let isNew: Bool

    var name: String
    var shop: String
    var priceText: String
    var purchasedOn: Date {
        // Until the user picks another day it arrived the same day, even with the question already
        // answered. Any other start, such as today, would lengthen the warranty unnoticed.
        didSet {
            if !arrivedLater || Day(deliveredOn) == Day(oldValue) { deliveredOn = purchasedOn }
        }
    }
    var arrivedLater: Bool
    var deliveredOn: Date
    var term: WarrantyTerm
    /// The last day covered, when the user picks a date.
    var endsOn: Date
    var areaID: UUID?
    var serialNumber: String
    var notes: String
    var documentNumber: String

    /// The saved photos the user has not removed.
    private(set) var savedPhotoIDs: [UUID]
    /// The photos added in the form.
    private(set) var newPhotos: [NewPhoto] = []
    /// Whether an invoice's code has filled in the form.
    private(set) var hasReadCode = false
    private(set) var isWorking = false
    var problem: LocalizedStringResource?

    @ObservationIgnored private let library: Library
    @ObservationIgnored private let addedAt: Date
    @ObservationIgnored private var shopTaxID: String?
    @ObservationIgnored private var atcud: String?
    /// The invoice number the ATCUD came with: once the user writes another, it no longer applies.
    @ObservationIgnored private var atcudDocumentNumber: String
    /// The form as it opened, to tell whether anything changed.
    @ObservationIgnored private var original: Purchase?
    @ObservationIgnored private var originalPriceText = ""
    /// The code that last filled in the form, so that a second one can correct what it filled in.
    @ObservationIgnored private var appliedCode: FiscalCode?
    /// The shop's number and name that came with that code, if they were filled in.
    @ObservationIgnored private var appliedShopTaxID: String?
    @ObservationIgnored private var appliedShop: String?

    /// Starts a new purchase.
    convenience init(library: Library, areaID: UUID?) {
        self.init(
            library: library, purchase: Purchase(name: "", purchasedOn: Day(.now), areaID: areaID), isNew: true
        )
    }

    /// Opens a saved purchase for editing.
    convenience init(library: Library, editing purchase: Purchase) {
        self.init(library: library, purchase: purchase, isNew: false)
    }

    private init(library: Library, purchase: Purchase, isNew: Bool) {
        self.library = library
        self.isNew = isNew
        id = purchase.id
        addedAt = purchase.addedAt
        shopTaxID = purchase.shopTaxID
        atcud = purchase.atcud
        atcudDocumentNumber = purchase.documentNumber
        name = purchase.name
        shop = purchase.shop
        priceText = purchase.price.map { Price.text($0) } ?? ""
        purchasedOn = purchase.purchasedOn.date()
        arrivedLater = purchase.deliveredOn != nil
        deliveredOn = purchase.warrantyStart.date()
        term = WarrantyTerm(purchase.warranty)
        endsOn = (purchase.warrantyEnd ?? purchase.warrantyStart.adding(months: Warranty.legalMonths)).date()
        areaID = purchase.areaID
        serialNumber = purchase.serialNumber
        notes = purchase.notes
        documentNumber = purchase.documentNumber
        savedPhotoIDs = purchase.photoIDs
        original = self.purchase
        originalPriceText = priceText
    }

    // MARK: - What the form says

    /// The purchase as the form has it now, without the new photos.
    var purchase: Purchase {
        let boughtOn = Day(purchasedOn)
        // A picker keeps its old day when the day it must follow moves past it.
        let arrivedOn = arrivedLater ? max(Day(deliveredOn), boughtOn) : nil
        let warranty: Warranty = if let months = term.months {
            .months(months)
        } else if term == .otherDate {
            .until(max(Day(endsOn), arrivedOn ?? boughtOn))
        } else {
            .noWarranty
        }
        return Purchase(
            id: id,
            name: name.trimmed,
            shop: shop.trimmed,
            price: Price.parse(priceText),
            purchasedOn: boughtOn,
            deliveredOn: arrivedOn,
            warranty: warranty,
            areaID: areaID,
            serialNumber: serialNumber.trimmed,
            notes: notes.trimmed,
            documentNumber: documentNumber.trimmed,
            atcud: documentNumber.trimmed == atcudDocumentNumber ? atcud : nil,
            shopTaxID: shopTaxID,
            photoIDs: savedPhotoIDs,
            addedAt: addedAt
        )
    }

    var isPriceWrong: Bool {
        !priceText.trimmed.isEmpty && Price.parse(priceText) == nil
    }

    var canSave: Bool {
        !name.trimmed.isEmpty && !isPriceWrong && !isWorking
    }

    var hasChanges: Bool {
        isWorking || purchase != original || priceText != originalPriceText || !newPhotos.isEmpty
    }

    var photoCount: Int {
        savedPhotoIDs.count + newPhotos.count
    }

    /// The photos to show, saved ones first.
    var photos: [PhotoSource] {
        savedPhotoIDs.map { .file(library.files.photoURL($0)) } + newPhotos.map { .memory($0) }
    }

    // MARK: - Filling it in

    /// Fills in what an invoice's code says, without replacing anything the user wrote or saved.
    ///
    /// The date of a new purchase counts as empty while it is still the day the form opened with.
    func apply(_ code: FiscalCode) {
        let day = Day(purchasedOn)
        if isNew, day == original?.purchasedOn || day == appliedCode?.day {
            purchasedOn = code.day.date()
        }
        if priceText.trimmed.isEmpty || priceText == appliedCode.map({ Price.text($0.total) }) {
            priceText = Price.text(code.total)
        }
        if documentNumber.trimmed.isEmpty || documentNumber == appliedCode?.documentNumber {
            documentNumber = code.documentNumber
        }
        if documentNumber.trimmed == code.documentNumber.trimmed {
            atcud = code.atcud
            atcudDocumentNumber = code.documentNumber.trimmed
        }
        // The number and the name go together: the app offers the name again for that number.
        if isNew || shopTaxID == nil || shopTaxID == appliedShopTaxID {
            shopTaxID = code.shopTaxID
            appliedShopTaxID = code.shopTaxID
        }
        if shopTaxID == code.shopTaxID, shop.trimmed.isEmpty || shop == appliedShop {
            // Emptied when the new shop is unknown: the first one's name would be kept under its number.
            appliedShop = library.shopName(taxID: code.shopTaxID)
            shop = appliedShop ?? ""
        }
        appliedCode = code
        hasReadCode = true
    }

    /// Adds pictures already in memory.
    func add(_ pictures: [Data]) async {
        await add(pictures.map { picture in { picture } })
    }

    /// Adds pictures, and fills in the form if one of them shows an invoice's code.
    ///
    /// They are read one at a time, so that ten large ones are never in memory together. The form
    /// cannot be saved until all have arrived: one may still be on its way from iCloud.
    func add(_ readers: [@MainActor () async throws -> Data]) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        for reader in readers {
            guard photoCount < Self.maximumPhotos else {
                problem = "A purchase can have 10 photos at most."
                return
            }
            let picture: Data
            do {
                picture = try await reader()
                newPhotos.append(NewPhoto(data: try await ReceiptImage.prepared(from: picture)))
            } catch {
                problem = "One of the photos could not be read."
                continue
            }
            // The code is read from the original, which has more detail than what is kept.
            if !hasReadCode, documentNumber.trimmed.isEmpty,
                let code = await ReceiptCodeReader.fiscalCode(in: picture) {
                apply(code)
            }
        }
    }

    func remove(_ photo: PhotoSource) {
        switch photo {
        case .file(let url): savedPhotoIDs.removeAll { library.files.photoURL($0) == url }
        case .memory(let photo): newPhotos.removeAll { $0.id == photo.id }
        }
    }

    // MARK: - Saving

    /// Saves the purchase.
    ///
    /// - Returns: Whether it was saved; when not, `problem` says why.
    func save() -> Bool {
        guard canSave else { return false }
        do {
            try library.save(purchase, adding: newPhotos.map(\.data))
            return true
        } catch {
            problem = "The purchase could not be saved. Check that the iPhone has free space, then try again."
            return false
        }
    }
}
