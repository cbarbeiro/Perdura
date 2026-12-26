import Foundation
import Testing

@testable import Perdura

struct RecoveryCodeTests {
    @Test
    func isLongRandomAndReadable() {
        let codes = (0..<200).map { _ in RecoveryCode.random() }
        #expect(Set(codes).count == codes.count)
        for code in codes {
            #expect(code.characters.count == 25)
            #expect(!code.characters.contains { "ILOU".contains($0) })
            #expect(code.formatted.split(separator: "-").map(\.count) == [5, 5, 5, 5, 5])
            #expect(RecoveryCode(code.formatted) == code)
        }
    }

    @Test
    func forgivesHowItIsTyped() {
        let code = RecoveryCode("01234-56789-ABCDE-FGHJK-MNPQR")
        #expect(code != nil)
        #expect(RecoveryCode(" o1234 56789 abcde fghjk mnpqr\n") == code)
        #expect(RecoveryCode("0l23456789ABCDEFGHJKMNPQR") == code)
        #expect(RecoveryCode("0I23456789ABCDEFGHJKMNPQR") == code)
    }

    @Test(arguments: ["", "01234", "01234-56789-ABCDE-FGHJK-MNPQRS", "01234-56789-ABCDE-FGHJK-MNPQU", "é1234-56789-ABCDE-FGHJK-MNPQR"])
    func refusesWhatIsNotACode(typed: String) {
        #expect(RecoveryCode(typed) == nil)
    }

    @Test
    func staysInTheKeychain() throws {
        let store = RecoveryCodeStore(service: "com.cbarbeiro.perdura.tests.\(UUID().uuidString)")
        defer { store.delete() }
        #expect(try store.load() == nil)
        let first = RecoveryCode.random()
        try store.save(first)
        #expect(try store.load() == first)
        let second = RecoveryCode.random()
        try store.save(second)
        #expect(try store.load() == second)
        store.delete()
        #expect(try store.load() == nil)
    }
}
