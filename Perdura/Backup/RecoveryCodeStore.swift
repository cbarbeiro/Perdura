import Foundation
import Security

/// Keeps the recovery code in the iPhone's keychain, readable only while it is unlocked.
///
/// The entry never leaves this iPhone, not even in its backup: whoever gets a copy of the backup
/// files must not find the code beside them. On a new iPhone the user types the code they saved.
struct RecoveryCodeStore: Sendable {
    struct Problem: Error {
        let status: OSStatus
    }

    private let service: String

    init(service: String = "com.cbarbeiro.perdura.recovery-code") {
        self.service = service
    }

    /// The saved code, or nothing when there is none yet.
    func load() throws -> RecoveryCode? {
        var query = entry
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            return (result as? Data).flatMap { String(data: $0, encoding: .utf8) }.flatMap { RecoveryCode($0) }
        case errSecItemNotFound:
            return nil
        default:
            throw Problem(status: status)
        }
    }

    /// Saves a code in the place of the earlier one.
    func save(_ code: RecoveryCode) throws {
        let value: [CFString: Any] = [
            kSecValueData: Data(code.characters.utf8),
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        var status = SecItemUpdate(entry as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(entry.merging(value) { $1 } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw Problem(status: status) }
    }

    func delete() {
        SecItemDelete(entry as CFDictionary)
    }

    private var entry: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "backup",
            kSecAttrSynchronizable: false,
        ]
    }
}
