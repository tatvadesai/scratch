import AppKit
import Carbon.HIToolbox

/// Minimal Carbon-based global hotkey. Registers one combo and invokes a handler when pressed.
final class GlobalHotKey {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private let handler: () -> Void
    private let id: UInt32

    private static var registry: [UInt32: GlobalHotKey] = [:]
    private static var nextID: UInt32 = 1

    init(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        self.handler = handler
        self.id = Self.nextID
        Self.nextID += 1
        Self.registry[id] = self

        let signature: OSType = 0x53435243 // 'SCRC'
        let hotKeyID = EventHotKeyID(signature: signature, id: id)

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, eventRef, _ -> OSStatus in
            guard let eventRef else { return noErr }
            var fired = EventHotKeyID()
            let status = GetEventParameter(
                eventRef, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &fired
            )
            if status == noErr, let target = GlobalHotKey.registry[fired.id] {
                target.handler()
            }
            return noErr
        }, 1, &spec, nil, &eventHandler)

        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
        Self.registry.removeValue(forKey: id)
    }
}
