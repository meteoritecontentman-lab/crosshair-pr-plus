import AppKit
import Carbon.HIToolbox

/// System-wide hotkeys registered with Carbon. Unlike
/// NSEvent.addGlobalMonitorForEvents, Carbon hotkeys do not require the
/// Accessibility permission, so they work on a fresh install.
final class GlobalHotkeys {
    static let shared = GlobalHotkeys()

    /// 1 builder, 2 toggle, 3 next, 4 previous, 5 size up, 6 size down, 7 recenter
    var onAction: ((Int) -> Void)?

    private var hotKeyRefs: [EventHotKeyRef] = []
    private var handlerRef: EventHandlerRef?

    private init() {}

    func register() {
        guard hotKeyRefs.isEmpty else { return }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(),
                                         { _, event, userData in
            guard let event, let userData else { return noErr }
            var hotKeyID = EventHotKeyID()
            let err = GetEventParameter(event,
                                        EventParamName(kEventParamDirectObject),
                                        EventParamType(typeEventHotKeyID),
                                        nil,
                                        MemoryLayout<EventHotKeyID>.size,
                                        nil,
                                        &hotKeyID)
            guard err == noErr else { return err }
            let manager = Unmanaged<GlobalHotkeys>
                .fromOpaque(userData)
                .takeUnretainedValue()
            let id = Int(hotKeyID.id)
            DispatchQueue.main.async { manager.onAction?(id) }
            return noErr
        }, 1, &eventType, Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
        if status != noErr {
            NSLog("[crosshair] hotkey handler install failed: %d", status)
        }

        let signature = OSType(0x50524C53) // 'PRLS'
        let bindings: [(UInt32, Int)] = [
            (UInt32(kVK_ANSI_B), 1),
            (UInt32(kVK_ANSI_X), 2),
            (UInt32(kVK_ANSI_N), 3),
            (UInt32(kVK_ANSI_P), 4),
            (UInt32(kVK_ANSI_Equal), 5),
            (UInt32(kVK_ANSI_Minus), 6),
            (UInt32(kVK_ANSI_0), 7)
        ]

        for (keyCode, id) in bindings {
            var ref: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: signature, id: UInt32(id))
            let err = RegisterEventHotKey(keyCode,
                                          UInt32(cmdKey | shiftKey),
                                          hotKeyID,
                                          GetApplicationEventTarget(),
                                          0,
                                          &ref)
            if err == noErr, let ref {
                hotKeyRefs.append(ref)
            } else {
                NSLog("[crosshair] hotkey %d registration failed: %d", id, err)
            }
        }
        NSLog("[crosshair] registered %d global hotkeys", hotKeyRefs.count)
    }

    func unregister() {
        for ref in hotKeyRefs { UnregisterEventHotKey(ref) }
        hotKeyRefs.removeAll()
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    deinit { unregister() }
}
