import Foundation
import Testing

@testable import Perdura

struct FiscalCodeTests {
    @Test
    func readsAnInvoice() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        #expect(code.shopTaxID == "501234567")
        #expect(code.day == TestSupport.day("2026-03-01"))
        #expect(code.documentNumber == "FR 2026/15")
        #expect(code.atcud == "ABCD1234-15")
        #expect(code.total == Decimal(string: "24.20", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test(arguments: ["", "*H:0", "*H:", "*H:short-1", "*H:ABCD1234", "*H:<b>ABCD1234</b>-1"])
    func readsAnInvoiceWithoutAUsableATCUD(field: String) throws {
        let code = try #require(FiscalCode(payload: "A:501234567*F:20260301*G:FR 1/1\(field)*O:1.00"))
        #expect(code.atcud == nil)
    }

    @Test
    func neverKeepsTheBuyersTaxNumber() throws {
        let code = try #require(FiscalCode(payload: TestSupport.invoicePayload))
        var dumped = ""
        dump(code, to: &dumped)
        #expect(!dumped.contains("123456789"))
    }

    @Test(arguments: [
        "",
        "https://example.com/pay?A:501234567",
        "A:501234567*F:20260301*G:FR 1/1",
        "A:50123456*F:20260301*G:FR 1/1*O:1.00",
        "A:501234567*F:20260231*G:FR 1/1*O:1.00",
        "A:501234567*F:20260301*G:FR 1/1*O:-1.00",
        "A:501234567*F:20260301*G:FR 1/1*O:1,00",
        "A:501234567*F:20260301*G:FR 1/1*O:10000000.00",
        "A:501234567*F:20260301*G:FR\u{7}1/1*O:1.00",
        "A:501234567*A:501234568*F:20260301*G:FR 1/1*O:1.00",
        "A:501234567*F:20260301*G:*O:1.00",
        "A:501234567*F:20260301*G:FR 1/1*O:1.00*javascript:alert(1)",
        "A:501234567*D:NC*F:20260301*G:NC 1/1*O:1.00",
        // Invisible characters that turn the text around, and years no invoice has.
        "A:501234567*F:20260301*G:FR\u{202E}1/1*O:1.00",
        "A:501234567*F:00000301*G:FR 1/1*O:1.00",
        "A:501234567*F:99990301*G:FR 1/1*O:1.00",
        "WIFI:T:WPA;S:Example;P:example;;",
    ])
    func refusesAnythingElse(payload: String) {
        #expect(FiscalCode(payload: payload) == nil)
    }

    @Test
    func refusesOverlongText() {
        let long = TestSupport.invoicePayload + "*S:" + String(repeating: "x", count: FiscalCode.maximumLength)
        #expect(FiscalCode(payload: long) == nil)
    }
}
