/// The code that opens the user's backups: 25 random characters, so about 125 bits.
///
/// The app makes it, instead of asking for a password, because a password people can remember is
/// one a computer can guess once it has the file.
struct RecoveryCode: Hashable, Sendable {
    /// The characters, without separators.
    let characters: String

    static let length = 25
    private static let groupLength = 5
    /// Digits and capitals without I, L, O and U, which are easily misread or misheard.
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    /// Makes a new code from the system's secure random numbers.
    static func random() -> RecoveryCode {
        var generator = SystemRandomNumberGenerator()
        let characters = (0..<length).map { _ in
            alphabet[Int.random(in: alphabet.indices, using: &generator)]
        }
        return RecoveryCode(checked: String(characters))
    }

    /// Reads a code the user typed or pasted, forgiving small letters, spaces, hyphens and the usual
    /// confusions between letters and digits.
    init?(_ typed: String) {
        var characters = ""
        for character in typed.uppercased() where !character.isWhitespace && character != "-" {
            let meant: Character = switch character {
            case "O": "0"
            case "I", "L": "1"
            default: character
            }
            guard Self.alphabet.contains(meant), characters.count < Self.length else { return nil }
            characters.append(meant)
        }
        guard characters.count == Self.length else { return nil }
        self.characters = characters
    }

    private init(checked characters: String) {
        self.characters = characters
    }

    /// The code in groups of five, as it is shown.
    var formatted: String {
        let all = Array(characters)
        return stride(from: 0, to: all.count, by: Self.groupLength)
            .map { String(all[$0..<min($0 + Self.groupLength, all.count)]) }
            .joined(separator: "-")
    }
}
