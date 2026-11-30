import Carbon
import Foundation

@MainActor
final class HotKeys {
    private struct Registration {
        let shortcut: Shortcut
        let ref: EventHotKeyRef
        let eventID: UInt32
    }

    private static let signature: OSType = 0x54415354 // TAST
    private var handler: EventHandlerRef?
    private var registrations: [UUID: Registration] = [:]
    private var mappingIDs: [UInt32: UUID] = [:]
    private var pressed: Set<UInt32> = []
    private var nextID: UInt32 = 0
    var onPress: ((UUID) -> Void)?

    deinit {
        for registration in registrations.values { UnregisterEventHotKey(registration.ref) }
        if let handler { RemoveEventHandler(handler) }
    }

    func register(_ shortcut: Shortcut, for id: UUID) -> Bool {
        if registrations[id]?.shortcut == shortcut { return true }
        guard installHandler() else { return false }
        nextID &+= 1
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: nextID)
        var ref: EventHotKeyRef?
        let result = RegisterEventHotKey(UInt32(shortcut.keyCode), shortcut.carbonModifiers,
            hotKeyID, GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &ref)
        guard result == noErr, let ref else { return false }
        unregister(id)
        registrations[id] = Registration(shortcut: shortcut, ref: ref, eventID: nextID)
        mappingIDs[nextID] = id
        return true
    }

    func unregister(_ id: UUID) {
        guard let registration = registrations.removeValue(forKey: id) else { return }
        UnregisterEventHotKey(registration.ref)
        mappingIDs.removeValue(forKey: registration.eventID)
        pressed.remove(registration.eventID)
    }

    func unregisterAll() {
        for id in Array(registrations.keys) { unregister(id) }
    }

    private func installHandler() -> Bool {
        if handler != nil { return true }
        let types = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        ]
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let event, let userData else { return OSStatus(eventNotHandledErr) }
            var keyID = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &keyID)
            guard result == noErr else { return result }
            let keys = Unmanaged<HotKeys>.fromOpaque(userData).takeUnretainedValue()
            let kind = GetEventKind(event)
            return MainActor.assumeIsolated { keys.handle(keyID, kind: kind) }
        }, types.count, types, Unmanaged.passUnretained(self).toOpaque(), &handler)
        return status == noErr
    }

    private func handle(_ key: EventHotKeyID, kind: UInt32) -> OSStatus {
        guard key.signature == Self.signature, let id = mappingIDs[key.id] else {
            return OSStatus(eventNotHandledErr)
        }
        if kind == UInt32(kEventHotKeyReleased) {
            pressed.remove(key.id)
        } else if pressed.insert(key.id).inserted {
            // Apple events can run a nested run loop. Finish handling the keyboard event first.
            DispatchQueue.main.async { [weak self] in self?.onPress?(id) }
        }
        return noErr
    }
}
