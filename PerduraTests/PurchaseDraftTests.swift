import Foundation
import Testing

@testable import Perdura

@MainActor
struct PurchaseDraftTests {
    private let library = TestSupport.newLibrary()

    @Test
    func needsOnlyAName() {
        let draft = PurchaseDraft(library: library, areaID: nil)
        #expect(!draft.canSave)
        #expect(!draft.hasChanges)
        draft.name = "   "
        #expect(!draft.canSave)
        draft.name = " Kettle "
        #expect(draft.canSave)
        #expect(draft.hasChanges)
        #expect(draft.save())
        #expect(library.purchases.map(\.name) == ["Kettle"])
        #expect(library.purchases.first?.purchasedOn == Day(.now))
    }

    @Test
    func aWrongPriceIsNotLostSilently() {
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.name = "Kettle"
        draft.priceText = "12,,3"
        #expect(draft.isPriceWrong)
        #expect(!draft.canSave)
        draft.priceText = "12,30"
        #expect(draft.canSave)
    }

    @Test
    func theCodeFillsInOnlyWhatIsEmpty() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.priceText = "10"
        draft.apply(code)
        #expect(draft.purchase.price == 10)
        #expect(draft.purchase.purchasedOn == code.day)
        #expect(draft.purchase.documentNumber == "FR 2026/15")
        #expect(draft.purchase.shopTaxID == "501234567")
        #expect(draft.shop.isEmpty)
        #expect(draft.hasReadCode)
    }

    @Test
    func aSecondCodeCorrectsTheFirst() throws {
        let first = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let second = try #require(FiscalCode(payload: "A:509999999*F:20260405*G:FT 1/2*O:99.90"))
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.apply(first)
        draft.apply(second)
        #expect(draft.purchase.purchasedOn == second.day)
        #expect(draft.purchase.price == second.total)
        #expect(draft.purchase.documentNumber == "FT 1/2")
        #expect(draft.purchase.shopTaxID == "509999999")
    }

    @Test
    func theATCUDStaysWithItsInvoice() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.name = "Kettle"
        draft.apply(code)
        #expect(draft.purchase.atcud == "ABCD1234-15")
        #expect(draft.save())

        let saved = try #require(library.purchases.first)
        #expect(saved.matches("ABCD1234"))
        let edited = PurchaseDraft(library: library, editing: saved)
        #expect(!edited.hasChanges)
        edited.documentNumber = "FT 9/9"
        #expect(edited.purchase.atcud == nil)

        // The user's own number stays, so the code's ATCUD would belong to another invoice.
        let typed = PurchaseDraft(library: library, areaID: nil)
        typed.documentNumber = "FT 9/9"
        typed.apply(code)
        #expect(typed.purchase.documentNumber == "FT 9/9")
        #expect(typed.purchase.atcud == nil)
    }

    @Test
    func aCodeNeverMovesADateTheUserSet() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let new = PurchaseDraft(library: library, areaID: nil)
        new.purchasedOn = TestSupport.day("2025-05-05").date()
        new.apply(code)
        #expect(new.purchase.purchasedOn == TestSupport.day("2025-05-05"))

        let saved = PurchaseDraft(library: library, editing: TestSupport.purchase(on: "2025-06-06"))
        saved.apply(code)
        #expect(saved.purchase.purchasedOn == TestSupport.day("2025-06-06"))
        #expect(saved.purchase.documentNumber == "FR 2026/15")
    }

    @Test
    func cannotBeSavedWhileAPhotoIsStillArriving() async {
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.name = "Kettle"
        #expect(draft.canSave)
        await draft.add([
            {
                // As if the photo were still on its way from iCloud.
                #expect(draft.isWorking)
                #expect(!draft.canSave)
                #expect(draft.hasChanges)
                #expect(!draft.save())
                return TestSupport.plainPhoto()
            },
        ])
        #expect(draft.canSave)
        #expect(draft.photoCount == 1)
    }

    @Test
    func knowsTheShopTheSecondTime() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let first = PurchaseDraft(library: library, areaID: nil)
        first.name = "Kettle"
        first.shop = "Loja Exemplo"
        first.apply(code)
        #expect(first.save())

        let second = PurchaseDraft(library: library, areaID: nil)
        second.apply(code)
        #expect(second.shop == "Loja Exemplo")
    }

    @Test
    func aSecondCodeCorrectsTheShopToo() throws {
        var known = TestSupport.purchase()
        known.shop = "Loja Exemplo"
        known.shopTaxID = "501234567"
        try library.save(known)
        let wrong = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let right = try #require(FiscalCode(payload: "A:509999999*F:20260405*G:FT 1/2*O:99.90"))

        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.apply(wrong)
        #expect(draft.shop == "Loja Exemplo")
        draft.apply(right)
        #expect(draft.shop.isEmpty)
        #expect(draft.purchase.shopTaxID == "509999999")
        draft.apply(wrong)
        #expect(draft.shop == "Loja Exemplo")

        // A name the user wrote stays.
        draft.shop = "Outra Loja"
        draft.apply(right)
        #expect(draft.shop == "Outra Loja")
    }

    @Test
    func theShopsNameAndNumberStayTogetherWhenEditing() throws {
        var known = TestSupport.purchase("Known")
        known.shop = "Loja Exemplo"
        known.shopTaxID = "501234567"
        try library.save(known)
        let wrong = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let right = try #require(FiscalCode(payload: "A:509999999*F:20260405*G:FT 1/2*O:99.90"))

        let typed = PurchaseDraft(library: library, editing: TestSupport.purchase())
        typed.apply(wrong)
        #expect(typed.shop == "Loja Exemplo")
        #expect(typed.purchase.shopTaxID == "501234567")
        typed.apply(right)
        #expect(typed.shop.isEmpty)
        #expect(typed.purchase.shopTaxID == "509999999")

        // A number that was already saved stays, so another shop's name must not join it.
        var saved = TestSupport.purchase()
        saved.shopTaxID = "508888888"
        let numbered = PurchaseDraft(library: library, editing: saved)
        numbered.apply(wrong)
        #expect(numbered.purchase.shopTaxID == "508888888")
        #expect(numbered.shop.isEmpty)
    }

    @Test
    func theDeliveryFollowsThePurchaseUntilADayIsChosen() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.arrivedLater = true
        draft.apply(code)
        #expect(draft.purchase.deliveredOn == code.day)
        #expect(draft.purchase.warrantyStart == code.day)
    }

    @Test
    func theDeliveryStartsOnTheDayOfPurchase() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.apply(code)
        draft.arrivedLater = true
        #expect(draft.purchase.deliveredOn == code.day)

        // A day the user chose does not follow the purchase any more.
        draft.deliveredOn = TestSupport.day("2026-03-10").date()
        draft.purchasedOn = TestSupport.day("2026-03-05").date()
        #expect(draft.purchase.deliveredOn == TestSupport.day("2026-03-10"))
    }

    @Test
    func aPhotoOfTheInvoiceFillsInTheForm() async {
        let draft = PurchaseDraft(library: library, areaID: nil)
        await draft.add([TestSupport.photo(ofCode: TestSupport.invoicePayload)])
        #expect(draft.photoCount == 1)
        #expect(draft.hasReadCode)
        #expect(Price.parse(draft.priceText) == Decimal(string: "24.20", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test
    func aBadPhotoIsReportedAndTheOthersStay() async {
        let draft = PurchaseDraft(library: library, areaID: nil)
        await draft.add([Data("no picture".utf8), TestSupport.plainPhoto()])
        #expect(draft.photoCount == 1)
        #expect(draft.problem != nil)
    }

    @Test
    func stopsAtTenPhotos() async {
        let draft = PurchaseDraft(library: library, areaID: nil)
        await draft.add(Array(repeating: TestSupport.plainPhoto(), count: 12))
        #expect(draft.photoCount == PurchaseDraft.maximumPhotos)
        #expect(draft.problem != nil)
    }

    @Test
    func editingChangesOnlyWhatWasChanged() async throws {
        var purchase = TestSupport.purchase()
        purchase.shop = "Loja Exemplo"
        purchase.price = Decimal(string: "549.90")
        purchase.deliveredOn = TestSupport.day("2026-03-10")
        purchase.warranty = .months(18)
        purchase.areaID = library.areas.first?.id
        try library.save(purchase, adding: [TestSupport.plainPhoto()])
        let saved = try #require(library.purchase(purchase.id))

        let draft = PurchaseDraft(library: library, editing: saved)
        #expect(!draft.hasChanges)
        #expect(draft.purchase == saved)

        draft.name = "Teapot"
        draft.remove(try #require(draft.photos.first))
        await draft.add([TestSupport.plainPhoto(width: 40)])
        #expect(draft.save())
        let changed = try #require(library.purchase(purchase.id))
        #expect(changed.name == "Teapot")
        #expect(changed.warranty == .months(18))
        #expect(changed.photoIDs.count == 1)
        #expect(changed.photoIDs != saved.photoIDs)
        #expect(library.purchases.count == 1)
    }

    @Test
    func datesStayInOrder() {
        let draft = PurchaseDraft(library: library, areaID: nil)
        draft.arrivedLater = true
        draft.deliveredOn = TestSupport.day("2026-03-01").date()
        draft.term = .otherDate
        draft.endsOn = TestSupport.day("2026-02-01").date()
        draft.purchasedOn = TestSupport.day("2026-04-01").date()
        #expect(draft.purchase.deliveredOn == TestSupport.day("2026-04-01"))
        #expect(draft.purchase.warrantyEnd == TestSupport.day("2026-04-01"))
    }
}
