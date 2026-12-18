import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let store = ClipStore()
    private let loginItem = LoginItem()
    private lazy var watcher = ClipboardWatcher(store: store)
    private var hotKey: HotKey?
    /// The app you were in before opening Clippy, so focus goes back there to paste.
    private var previousApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "paperclip", accessibilityDescription: "Clippy")
            image?.isTemplate = true
            button.image = image
            button.target = self
            button.action = #selector(togglePopover)
        }

        watcher.start()

        let content = ContentView(
            store: store,
            watcher: watcher,
            loginItem: loginItem,
            onCopy: { [weak self] item in self?.copyAndClose(item) },
            onQuit: { NSApp.terminate(nil) }
        )
        popover.contentViewController = NSHostingController(rootView: content)
        popover.contentSize = NSSize(width: 380, height: 520)
        popover.behavior = .transient
        popover.animates = true
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.delegate = self

        hotKey = HotKey { [weak self] in self?.togglePopover() }
        loginItem.setupOnFirstLaunch()
    }

    @objc func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        let front = NSWorkspace.shared.frontmostApplication
        if front?.bundleIdentifier != Bundle.main.bundleIdentifier { previousApp = front }
        watcher.refreshAccessStatus()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func copyAndClose(_ item: ClipItem) {
        watcher.copy(item.text)
        popover.performClose(nil)
    }

    func popoverDidClose(_ notification: Notification) {
        // If Clippy still has focus (copied, pressed Esc, or used the shortcut),
        // hand focus back to the app you were in so you can paste right away.
        if NSApp.isActive { previousApp?.activate() }
    }
}
