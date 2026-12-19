import Foundation

public enum KeyCodeLookup {
    public static let keyCodes: ClosedRange<UInt16> = 0...127

    public static func keyCode(for key: Character, translate: (UInt16, _ shift: Bool) -> Character?) -> UInt16? {
        let wanted = key.lowercased()
        for shift in [false, true] {
            if let code = keyCodes.first(where: { translate($0, shift)?.lowercased() == wanted }) {
                return code
            }
        }
        return nil
    }
}
