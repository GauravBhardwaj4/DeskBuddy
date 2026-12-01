import AppKit
import DeskBuddyCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pet: PetController?
    private var menuBar: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = PetController(store: SettingsStore())
        let menuBar = MenuBarController(pet: controller)
        controller.contextMenu = menuBar.menu
        self.pet = controller
        self.menuBar = menuBar
        controller.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
