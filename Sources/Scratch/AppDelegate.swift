import AppKit
import SwiftUI
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: FloatingPanel?
    private var statusItem: NSStatusItem?
    private var hotKey: GlobalHotKey?
    private let store = NoteStore()
    private let themeManager = ThemeManager()
    private weak var launchAtLoginItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installMainMenu()
        installMenuBar()
        installPanel()
        installHotKey()
        showPanel()
    }

    // MARK: - Main menu (required for ⌘C/⌘V/⌘X/⌘A/⌘Z to dispatch through the responder chain)

    private func installMainMenu() {
        let mainMenu = NSMenu()

        // Application menu
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "Hide Scratch", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        appMenu.addItem({
            let i = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
            i.keyEquivalentModifierMask = [.command, .option]
            return i
        }())
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "Quit Scratch", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        // Edit menu — these selectors are dispatched up the responder chain to the focused NSTextView.
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"))
        editMenu.addItem({
            let i = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
            i.keyEquivalentModifierMask = [.command, .shift]
            return i
        }())
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem({
            let i = NSMenuItem(title: "Paste as Plain Text", action: Selector(("pasteAsPlainText:")), keyEquivalent: "v")
            i.keyEquivalentModifierMask = [.command, .shift]
            return i
        }())
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Status bar

    private func installMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "✎"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Toggle Scratch  ⌥A", action: #selector(toggle), keyEquivalent: ""))
        menu.addItem(.separator())
        let loginItem = NSMenuItem(title: launchAtLoginEnabled ? "✓ Launch at Login" : "Launch at Login",
                                   action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        menu.addItem(loginItem)
        launchAtLoginItem = loginItem
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    // MARK: - Launch at login

    private var launchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if launchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Launch-at-login toggle failed: %@", error.localizedDescription)
        }
        launchAtLoginItem?.title = launchAtLoginEnabled ? "✓ Launch at Login" : "Launch at Login"
    }

    // MARK: - Panel

    private func installPanel() {
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 540)
        )
        let view = ContentView(store: store, themeManager: themeManager)
        panel.contentView = NSHostingView(rootView: view)
        panel.center()
        self.panel = panel
    }

    private func showPanel() {
        guard let panel else { return }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        // Hand focus to the editor so typing / Wispr Flow / paste land in the right place.
        DispatchQueue.main.async {
            panel.makeFirstResponder(panel.contentView)
        }
    }

    @objc private func toggle() {
        guard let panel else { return }
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            showPanel()
        }
    }

    // MARK: - Hotkey

    private func installHotKey() {
        hotKey = GlobalHotKey(keyCode: UInt32(kVK_ANSI_A), modifiers: UInt32(optionKey)) { [weak self] in
            self?.toggle()
        }
    }
}
