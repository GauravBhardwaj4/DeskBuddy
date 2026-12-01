import AppKit
import DeskBuddyCore

/// Menu bar icon + the menu that is also used as the pet's right-click menu.
final class MenuBarController: NSObject, NSMenuDelegate {
    let menu = NSMenu()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let pet: PetController

    init(pet: PetController) {
        self.pet = pet
        super.init()
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "DeskBuddy")
            image?.isTemplate = true
            button.image = image
        }
        menu.delegate = self
        statusItem.menu = menu
    }

    // Rebuilt every time it opens so checkmarks and titles are always current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let s = pet.settings

        let header = NSMenuItem(title: "\(s.name) — feeling \(pet.moodDescription.lowercased())", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        add(menu, s.isHidden ? "Show \(s.name)" : "Hide \(s.name)", #selector(toggleHidden))
        add(menu, pet.isSleeping ? "Wake Up" : "Put to Sleep", #selector(toggleSleep))
        add(menu, "Give a Snack", #selector(snack))
        add(menu, "Rename…", #selector(renamePet))
        menu.addItem(.separator())

        let sizeMenu = NSMenu()
        for (title, value) in [("Small", 0.75), ("Medium", 1.0), ("Large", 1.3)] {
            let item = add(sizeMenu, title, #selector(setSize(_:)))
            item.representedObject = value
            item.state = abs(s.sizeScale - value) < 0.01 ? .on : .off
        }
        let sizeItem = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)

        let modeMenu = NSMenu()
        for mode in PersonalityMode.allCases {
            let item = add(modeMenu, mode.title, #selector(setMode(_:)))
            item.representedObject = mode.rawValue
            item.state = s.mode == mode ? .on : .off
        }
        let modeItem = NSMenuItem(title: "Personality", action: nil, keyEquivalent: "")
        modeItem.submenu = modeMenu
        menu.addItem(modeItem)
        menu.addItem(.separator())

        add(menu, "Always on Top", #selector(toggleTop)).state = s.alwaysOnTop ? .on : .off
        add(menu, "Click-Through Mode", #selector(toggleClickThrough)).state = s.clickThrough ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit DeskBuddy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @discardableResult
    private func add(_ menu: NSMenu, _ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
        return item
    }

    @objc private func toggleHidden() { pet.toggleHidden() }
    @objc private func toggleSleep() { pet.toggleSleep() }
    @objc private func snack() { pet.giveSnack() }
    @objc private func toggleTop() { pet.setAlwaysOnTop(!pet.settings.alwaysOnTop) }
    @objc private func toggleClickThrough() { pet.setClickThrough(!pet.settings.clickThrough) }

    @objc private func setSize(_ sender: NSMenuItem) {
        if let v = sender.representedObject as? Double { pet.setSize(v) }
    }

    @objc private func setMode(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let mode = PersonalityMode(rawValue: raw) { pet.setMode(mode) }
    }

    @objc private func renamePet() {
        NSApp.activate(ignoringOtherApps: true)   // only because you explicitly asked to rename
        let alert = NSAlert()
        alert.messageText = "Rename your buddy"
        alert.informativeText = "Up to 20 characters."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24))
        field.stringValue = pet.settings.name
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn { pet.rename(to: field.stringValue) }
    }
}
