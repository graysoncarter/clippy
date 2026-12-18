import AppKit
import Carbon.HIToolbox
import ServiceManagement

/// Global ⌃⌥V shortcut. Uses the Carbon hot-key API, which needs no extra permissions.
final class HotKey {
    private static var action: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    init(keyCode: Int = kVK_ANSI_V, modifiers: Int = controlKey | optionKey, action: @escaping () -> Void) {
        HotKey.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { HotKey.action?() }
            return noErr
        }, 1, &spec, nil, &handlerRef)
        let id = EventHotKeyID(signature: OSType(0x434C_5059), id: 1) // "CLPY"
        RegisterEventHotKey(UInt32(keyCode), UInt32(modifiers), id, GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}

/// Start-at-login, on by default the first time Clippy runs.
final class LoginItem: ObservableObject {
    @Published var enabled: Bool = SMAppService.mainApp.status == .enabled

    func setupOnFirstLaunch() {
        let key = "didSetUpLoginItem"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        set(true)
    }

    func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Clippy: login item change failed: \(error.localizedDescription)")
        }
        enabled = SMAppService.mainApp.status == .enabled
    }
}
