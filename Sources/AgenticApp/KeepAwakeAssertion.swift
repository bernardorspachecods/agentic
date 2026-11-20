import AgenticCore
import IOKit.pwr_mgt

extension KeepAwakeScope {
    /// The IOKit assertion type that prevents this scope's sleep.
    var assertionType: CFString {
        switch self {
        case .macOnly: kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        case .macAndDisplay: kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
        }
    }
}

/// The one IOKit power assertion that Keep Awake holds. It holds at most one at a time, and `hold`
/// releases the previous one before it creates another. The app owns it through `KeepAwakeModel`.
/// The system releases an assertion when its process ends, so a crash leaves nothing behind.
@MainActor
final class KeepAwakeAssertion {
    private var identifier: IOPMAssertionID?
    private var heldScope: KeepAwakeScope?

    /// True while an assertion is held.
    var isHeld: Bool { identifier != nil }

    /// Holds the assertion for `scope`. Returns false when the system refuses it, and then nothing is
    /// held. A hold that already covers `scope` is kept as it is.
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

    /// Releases the held assertion, if any.
    func release() {
        if let identifier {
            IOPMAssertionRelease(identifier)
        }
        identifier = nil
        heldScope = nil
    }
}
