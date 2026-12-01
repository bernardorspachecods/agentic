import AgenticCore
import IOKit.pwr_mgt

extension KeepAwakeScope {
    var assertionType: CFString {
        switch self {
        case .macOnly: kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        case .macAndDisplay: kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
        }
    }
}

@MainActor
final class KeepAwakeAssertion {
    private var identifier: IOPMAssertionID?
    private var heldScope: KeepAwakeScope?

    var isHeld: Bool { identifier != nil }

    func hold(_ scope: KeepAwakeScope) -> Bool {
        if heldScope == scope, isHeld { return true }
        release()
        var created: IOPMAssertionID = 0
        let status = IOPMAssertionCreateWithName(
            scope.assertionType,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            Strings.keepAwakeAssertionName as CFString,
            &created
        )
        guard status == kIOReturnSuccess else { return false }
        identifier = created
        heldScope = scope
        return true
    }

    func release() {
        if let identifier {
            IOPMAssertionRelease(identifier)
        }
        identifier = nil
        heldScope = nil
    }
}
