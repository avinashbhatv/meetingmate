import AppKit
import Carbon.HIToolbox

// MARK: - Global hotkey (⌥⌘J = join the next meeting). Carbon hotkeys need no special permission.

final class HotkeyManager {
    static let shared = HotkeyManager()
    var onPressed: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private init() {}

    func register() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ -> OSStatus in
            HotkeyManager.shared.onPressed?()
            return noErr
        }, 1, &spec, nil, &handlerRef)

        let id = EventHotKeyID(signature: OSType(0x4D544D54), id: 1) // "MTMT"
        RegisterEventHotKey(UInt32(kVK_ANSI_J), UInt32(optionKey | cmdKey), id, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    func unregister() {
        if let ref = hotKeyRef { UnregisterEventHotKey(ref); hotKeyRef = nil }
        if let h = handlerRef { RemoveEventHandler(h); handlerRef = nil }
    }
}
