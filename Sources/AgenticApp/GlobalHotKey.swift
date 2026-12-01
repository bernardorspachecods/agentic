import Carbon.HIToolbox
import Foundation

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

    private static let signature = OSType(0x4147_484B)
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

    fileprivate func handlePress(signature: OSType, id: UInt32) -> Bool {
        guard signature == hotKeyID.signature, id == hotKeyID.id else { return false }
        onPress()
        return true
    }
}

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
    return handled ? noErr : OSStatus(eventNotHandledErr)
}
