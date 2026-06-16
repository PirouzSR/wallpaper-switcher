import AppKit

@main
enum AppEntry {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let viewModel = WallpaperViewModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeAppMenu()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "photo.fill", accessibilityDescription: "Wallpaper Switcher")
            button.image?.isTemplate = true
            button.action = #selector(togglePopover)
            button.target = self
        }

        let vc = PopoverViewController(viewModel: viewModel)
        popover = NSPopover()
        popover.contentViewController = vc
        popover.behavior = .transient
        popover.delegate = self
    }

    /// Builds a single-item main menu (just the app menu) so only the app name
    /// shows in the menu bar while the popover is open — matching the original
    /// SwiftUI `AppOnlyMenu` behavior, without SwiftUI re-injecting items.
    private func makeAppMenu() -> NSMenu {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)

        let appMenu = NSMenu()
        appItem.submenu = appMenu

        let appName = "Wallpaper Switcher"
        appMenu.addItem(
            withTitle: "About \(appName)",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "Quit \(appName)",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        return mainMenu
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.close()
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    // MARK: - NSPopoverDelegate

    func popoverWillShow(_ notification: Notification) {
        viewModel.loadThumbnail()
        NSApp.setActivationPolicy(.regular)
    }

    func popoverDidShow(_ notification: Notification) {
        NSApp.activate(ignoringOtherApps: true)
    }

    func popoverDidClose(_ notification: Notification) {
        viewModel.unloadThumbnail()
        NSApp.setActivationPolicy(.accessory)
    }
}
