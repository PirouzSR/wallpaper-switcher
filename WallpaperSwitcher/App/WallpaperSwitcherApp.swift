import AppKit
import SwiftUI

@main
struct WallpaperSwitcherApp: App {
    @State private var viewModel = WallpaperViewModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(viewModel)
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                    if let mainMenu = NSApp.mainMenu {
                        mainMenu.items.dropFirst().forEach { mainMenu.removeItem($0) }
                    }
                }
                .onDisappear {
                    NSApp.setActivationPolicy(.accessory)
                }
        } label: {
            Image(systemName: "photo.fill")
        }
        .menuBarExtraStyle(.window)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandGroup(replacing: .saveItem) { }
            CommandGroup(replacing: .importExport) { }
            CommandGroup(replacing: .printItem) { }
            CommandGroup(replacing: .undoRedo) { }
            CommandGroup(replacing: .pasteboard) { }
            CommandGroup(replacing: .textEditing) { }
            CommandGroup(replacing: .textFormatting) { }
            CommandGroup(replacing: .toolbar) { }
            CommandGroup(replacing: .sidebar) { }
            CommandGroup(replacing: .windowSize) { }
            CommandGroup(replacing: .windowArrangement) { }
            CommandGroup(replacing: .windowList) { }
            CommandGroup(replacing: .help) { }
        }
    }
}
