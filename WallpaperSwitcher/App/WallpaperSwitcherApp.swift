import AppKit
import SwiftUI

private class AppOnlyMenu: NSMenu {
    override func addItem(_ newItem: NSMenuItem) {
        guard items.isEmpty else { return }
        super.addItem(newItem)
    }
    override func insertItem(_ newItem: NSMenuItem, at index: Int) {
        guard items.isEmpty else { return }
        super.insertItem(newItem, at: 0)
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuObservation: NSKeyValueObservation?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuObservation = NSApp.observe(\.mainMenu, options: [.initial, .new]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.lockMenu() }
        }
    }

    func lockMenu() {
        guard let current = NSApp.mainMenu, !(current is AppOnlyMenu) else { return }
        let locked = AppOnlyMenu()
        if let appItem = current.items.first {
            current.removeItem(appItem)
            locked.addItem(appItem)
        }
        NSApp.mainMenu = locked
    }
}

@main
struct WallpaperSwitcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var viewModel = WallpaperViewModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(viewModel)
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                    DispatchQueue.main.async { appDelegate.lockMenu() }
                }
                .onDisappear {
                    NSApp.setActivationPolicy(.accessory)
                }
        } label: {
            Image(systemName: "photo.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
