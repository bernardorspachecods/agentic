import Carbon.HIToolbox
import Foundation

/// Registers one system-wide keyboard shortcut with Carbon's `RegisterEventHotKey`, and calls `onPress`
/// on the main actor each time it is pressed while any app is in front. It needs no Accessibility
/// permission. Each instance has its own id, so a press reaches only the instance that registered it.
@MainActor
final class GlobalHotKey {
    struct Binding: Sendable, Equatable {
        let keyCode: UInt32
        let modifiers: UInt32
    }

    enum RegistrationError: Error, Equatable {
        case handlerFailed(OSStatus)
        case hotKeyFailed(OSStatus)
    }

    private static let signature = OSType(0x4147_484B) // "AGHK"
    private static var nextID: UInt32 = 1

    private let binding: Binding
    private let onPress: @MainActor () -> Void
    private let hotKeyID: EventHotKeyID
    private var handlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?

    init(binding: Binding, onPress: @escaping @MainActor () -> Void) {
        self.binding = binding
        self.onPress = onPress
        self.hotKeyID = EventHotKeyID(signature: Self.signature, id: Self.nextID)
        Self.nextID += 1
    }

    isolated deinit {
        unregister()
    }

    /// Installs the Carbon handler and registers the shortcut. A second call while registered does nothing.
    func register() throws {
        guard hotKeyRef == nil else { return }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        var handler: EventHandlerRef?
        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            globalHotKeyHandler,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handler
        )
        guard handlerStatus == noErr, let handler else {
            throw RegistrationError.handlerFailed(handlerStatus)
        }

        var reference: EventHotKeyRef?
        let hotKeyStatus = RegisterEventHotKey(
            binding.keyCode,
            binding.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &reference
        )
        guard hotKeyStatus == noErr, let reference else {
            RemoveEventHandler(handler)
            throw RegistrationError.hotKeyFailed(hotKeyStatus)
        }
        handlerRef = handler
        hotKeyRef = reference
    }

    /// Removes the shortcut and its handler. Does nothing when not registered.
    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    /// Calls `onPress` and returns true when the press carries this instance's id; otherwise returns false.
    fileprivate func handlePress(signature: OSType, id: UInt32) -> Bool {
        guard signature == hotKeyID.signature, id == hotKeyID.id else { return false }
        onPress()
        return true
    }
}

/// The Carbon callback. Application event handlers run on the main thread, so the instance named by
/// `userData` is reached on the main actor; each instance's handler ignores presses that carry another id.
private let globalHotKeyHandler: EventHandlerUPP = { _, event, userData in
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }
    var pressed = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &pressed
    )
    guard status == noErr else { return status }
    let owner = UInt(bitPattern: userData)
    let signature = pressed.signature
    let id = pressed.id
    let handled = MainActor.assumeIsolated { () -> Bool in
        guard let pointer = UnsafeMutableRawPointer(bitPattern: owner) else { return false }
        return Unmanaged<GlobalHotKey>.fromOpaque(pointer).takeUnretainedValue()
            .handlePress(signature: signature, id: id)
    }
    // Carbon passes an event on to the next handler until one returns noErr, so only the owner claims it.
    return handled ? noErr : OSStatus(eventNotHandledErr)
}
